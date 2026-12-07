import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/product_search_mode.dart';
import '../../services/open_food_facts_service.dart';
import '../../screens/scanner_page.dart';
import '../product_details/product_details_screen.dart';
import '../history/history_data_source.dart';

class ProductSearchScreen extends StatefulWidget {
  final ProductSearchMode mode;
  final String? initialQuery;

  const ProductSearchScreen({
    super.key,
    this.mode = ProductSearchMode.pantry,
    this.initialQuery,
  });

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {
  final _controller = TextEditingController();
  final _service = OpenFoodFactsService();

  List<Map<String, dynamic>> _results = [];

  bool _loading = false;
  String? _message;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();

    if (widget.initialQuery?.trim().isNotEmpty == true) {
      _controller.text = widget.initialQuery!.trim();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _search();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _service.dispose();
    super.dispose();
  }

  // Searches for real products and creates a generic fallback.
  Future<void> _search({bool scanned = false}) async {
    final query = _controller.text.trim();

    if (query.isEmpty) {
      return;
    }

    final id = ++_requestId;

    final generic = OpenFoodFactsService.generic(query);

    // Display the generic item immediately.
    setState(() {
      _loading = true;
      _message = null;
      _results = [generic];
    });

    List<Map<String, dynamic>> products = [];
    String? message;

    try {
      products = await _service.searchProducts(query);

      if (products.isEmpty) {
        message = 'No matching products. You can add a generic item.';
      }
    } catch (error) {
      debugPrint('Open Food Facts: $error');

      message =
          'Product database unavailable. '
          'You can still add a generic item.';
    }

    if (!mounted || id != _requestId) {
      return;
    }

    setState(() {
      _results = [...products, generic];
      _loading = false;
      _message = message;
    });

    // Automatically open the scanned product.
    if (scanned) {
      await _open(
        products.isEmpty ? generic : products.first,
        activity: 'Scanned',
      );
    }
  }

  // Opens the existing barcode scanner.
  Future<void> _scan() async {
    final code = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const ScannerPage()));

    if (!mounted || code == null || code.isEmpty) {
      return;
    }

    _controller.text = code;

    await _search(scanned: true);
  }

  // Opens product details and preserves existing search history.
  Future<void> _open(
    Map<String, dynamic> product, {
    bool record = true,
    String activity = 'Searched',
  }) async {
    if (record) {
      final uid = FirebaseAuth.instance.currentUser?.uid;

      if (uid != null) {
        try {
          final history = FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .collection('historyList');

          await history.add({
            ...product,
            'searchedAt': FieldValue.serverTimestamp(),
          });

          // Retain only the 20 most recent product searches.
          final newest = await history
              .orderBy('searchedAt', descending: true)
              .get();

          if (newest.docs.length > 20) {
            final batch = FirebaseFirestore.instance.batch();

            for (final oldDocument in newest.docs.skip(20)) {
              batch.delete(oldDocument.reference);
            }

            await batch.commit();
          }
        } catch (error) {
          debugPrint('Search history: $error');
        }

        // Records searched or scanned products in History
        try {
          await historyDataSource.addHistory({
            'name': product['name']?.toString() ?? 'Unknown product',
            'activity': activity,
            'details': '',
            'category': product['category']?.toString() ?? 'Unknown',
          }, uid: uid);
        } catch (error) {
          debugPrint('Unable to save history: $error');
        }
      }
    }

    if (!mounted) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen(localProduct: product),
      ),
    );
  }

  // Displays a real or generic product.
  Widget _tile(Map<String, dynamic> product, {bool record = true}) {
    final url = product['imageUrl']?.toString() ?? '';
    final generic = product['generic'] == true;

    return Card(
      child: ListTile(
        leading: url.isEmpty
            ? const Icon(Icons.shopping_bag)
            : Image.network(
                url,
                width: 48,
                height: 48,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) {
                  return const Icon(Icons.shopping_bag);
                },
              ),

        title: Text(product['name']?.toString() ?? 'Unknown product'),

        subtitle: Text(
          generic
              ? 'Generic item • enter details manually'
              : [product['brand'], product['size']]
                    .where((v) => v != null && v.toString().isNotEmpty)
                    .join(' • '),
        ),

        trailing: const Icon(Icons.chevron_right),

        onTap: () => _open(product, record: record),
      ),
    );
  }

  // Displays existing recent product searches.
  Widget _recent() {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Center(child: Text('Sign in to view history.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('historyList')
          .orderBy('searchedAt', descending: true)
          .limit(50)
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Could not load history: ${snapshot.error}'),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snapshot.data!.docs
            .map((d) => d.data())
            .where(
              (d) =>
                  d['activity'] == null ||
                  d['activity'] == 'Searched' ||
                  d['activity'] == 'Scanned',
            )
            .take(20)
            .toList();

        if (items.isEmpty) {
          return const Center(child: Text('No recent searches yet.'));
        }

        return ListView(
          children: [for (final item in items) _tile(item, record: false)],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.mode == ProductSearchMode.shoppingList
              ? 'Shopping List Search'
              : 'Product Search',
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,

          children: [
            TextField(
              controller: _controller,

              textInputAction: TextInputAction.search,

              onSubmitted: (_) => _search(),

              onChanged: (_) {
                ++_requestId;

                setState(() {
                  _results = [];
                  _loading = false;
                  _message = null;
                });
              },

              decoration: InputDecoration(
                hintText: 'Search product name or barcode',

                border: const OutlineInputBorder(),

                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () => _search(),
                    ),

                    IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: _scan,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            if (_loading) const LinearProgressIndicator(),

            if (_message != null)
              Padding(padding: const EdgeInsets.all(8), child: Text(_message!)),

            Expanded(
              child: _controller.text.trim().isEmpty
                  ? _recent()
                  : _results.isEmpty
                  ? const Center(child: Text('Tap search to find products.'))
                  : ListView(
                      children: [for (final item in _results) _tile(item)],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
