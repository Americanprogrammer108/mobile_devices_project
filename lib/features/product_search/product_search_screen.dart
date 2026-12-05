import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../routing/app_routes.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import '../../screens/scanner_page.dart';
import '../../models/product_search_mode.dart';

class ProductSearchScreen extends StatefulWidget {
  final ProductSearchMode mode;

  const ProductSearchScreen({
    super.key,
    this.mode = ProductSearchMode.pantry,
  });

  @override
  State<ProductSearchScreen> createState() => _ProductSearchScreenState();
}

class _ProductSearchScreenState extends State<ProductSearchScreen> {

  final _controller = TextEditingController();
  List<Product> _results = [];
  bool _loading = false;
  String? _error;
  int _requestId = 0;

  static const List<ProductField> _fields = [
    ProductField.BARCODE,
    ProductField.NAME,
    ProductField.BRANDS,
    ProductField.QUANTITY,
    ProductField.CATEGORIES,
    ProductField.IMAGE_FRONT_SMALL_URL,
  ];

  @override
  void initState() {
    super.initState();
    OpenFoodAPIConfiguration.userAgent = UserAgent(
      name: 'Smart Pantry',
      version: '1.0.0',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  CollectionReference<Map<String, dynamic>> _historyFor(String uid) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('historyList');
  }

  Map<String, dynamic> _productData(Product product) {
    return {
      'name': product.productName ?? 'Unknown product',
      'brand': product.brands ?? '',
      'size': product.quantity ?? '',
      'category': product.categories ?? '',
      'barcode': product.barcode ?? '',
      'imageUrl': product.imageFrontSmallUrl ?? '',
      // Keep the icon key expected by the existing product-details route.
      'image': Icons.shopping_bag,
    };
  }

  Future<void> _saveSearchHistory(Product product) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw FirebaseAuthException(
        code: 'unauthenticated',
        message: 'Sign in before saving search history.',
      );
    }

    final data = _productData(product);
    final history = _historyFor(uid);
    await history.add({
      'name': data['name'],
      'brand': data['brand'],
      'size': data['size'],
      'category': data['category'],
      'barcode': data['barcode'],
      'imageUrl': data['imageUrl'],
      'searchedAt': FieldValue.serverTimestamp(),
    });

    // The list starts empty. When the 21st item is added, delete the oldest.
    final newest = await history
        .orderBy('searchedAt', descending: true)
        .limit(21)
        .get();

    if (newest.docs.length > 20) {
      final batch = FirebaseFirestore.instance.batch();
      for (final oldDocument in newest.docs.skip(20)) {
        batch.delete(oldDocument.reference);
      }
      await batch.commit();
    }
  }

  Future<void> _openProduct(Product product) async {
    try {
      await _saveSearchHistory(product);
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? error.code)),
      );
      return;
    }

    if (!mounted) return;
    Navigator.pushNamed(
      context,
      AppRoutes.productDetails,
      arguments: product,
    );
  }

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) {
      ++_requestId;
      setState(() {
        _loading = false;
        _error = null;
        _results = [];
      });
      return;
    }

    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
      _results = [];
    });

    final config = ProductSearchQueryConfiguration(
      language: OpenFoodFactsLanguage.ENGLISH,
      fields: _fields,
      parametersList: [
        SearchTerms(
          terms: query.split(RegExp(r'\s+')).where((term) => term.isNotEmpty).toList(),
        ),
        const PageSize(size: 20),
        const PageNumber(page: 1),
        const SortBy(option: SortOption.POPULARITY),
      ],
      version: ProductQueryVersion.latestVersion,
    );

    try {
      final SearchResult result = await OpenFoodAPIClient.searchProducts(
        null,
        config,
      );
      if (!mounted || requestId != _requestId) return;
      final products = result.products ?? const <Product>[];
      setState(() {
        _results = products;
        _error = products.isEmpty ? 'No products found.' : null;
        _loading = false;
      });
    } catch (error, stackTrace) {
      if (!mounted || requestId != _requestId) return;
      debugPrint('Open Food Facts name search failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      setState(() {
        _error = kDebugMode
            ? 'Open Food Facts search failed: $error'
            : 'Could not reach Open Food Facts. Check your connection.';
        _loading = false;
      });
    }
  }

  Future<void> _scanBarcode() async {
    final barcode = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const ScannerPage()));
    if (!mounted || barcode == null || barcode.isEmpty) return;

    _controller.text = barcode;
    await _lookupBarcode(barcode);
  }

  Future<void> _lookupBarcode(String barcode) async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
      _results = [];
    });

    try {
      final result = await OpenFoodAPIClient.getProductV3(
        ProductQueryConfiguration(
          barcode,
          language: OpenFoodFactsLanguage.ENGLISH,
          fields: _fields,
          version: ProductQueryVersion.latestVersion,
        ),
      );
      if (!mounted || requestId != _requestId) return;
      final product = result.product;
      setState(() {
        _results = product == null ? const [] : [product];
        _error = product == null ? 'Product not found.' : null;
        _loading = false;
      });
    } catch (error, stackTrace) {
      if (!mounted || requestId != _requestId) return;
      debugPrint('Open Food Facts barcode lookup failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      setState(() {
        _error = kDebugMode
            ? 'Open Food Facts lookup failed: $error'
            : 'Could not reach Open Food Facts. Check your connection.';
        _loading = false;
      });
    }
  }

  Widget _productImage(Product product) {
    final imageUrl = product.imageFrontSmallUrl;
    if (imageUrl == null || imageUrl.isEmpty) {
      return const Icon(Icons.shopping_bag, size: 40);
    }
    return Image.network(
      imageUrl,
      width: 48,
      height: 48,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) =>
      const Icon(Icons.shopping_bag, size: 40),
    );
  }

  Widget _historyImage(String? imageUrl) {
    if (imageUrl == null || imageUrl.isEmpty) {
      return const Icon(Icons.history, size: 40);
    }
    return Image.network(
      imageUrl,
      width: 48,
      height: 48,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) =>
      const Icon(Icons.history, size: 40),
    );
  }

  Widget _buildRecentSearches() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Sign in to view search history.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _historyFor(uid)
          .orderBy('searchedAt', descending: true)
          .limit(20)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Could not load history: ${snapshot.error}',
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final historyItems = snapshot.data!.docs;
        if (historyItems.isEmpty) {
          return const Center(child: Text('No recent searches yet.'));
        }

        return ListView.builder(
          itemCount: historyItems.length,
          itemBuilder: (context, index) {
            final item = historyItems[index].data();
            final size = item['size'] as String? ?? '';
            final brand = item['brand'] as String? ?? '';
            final details = <String>[
              if (size.isNotEmpty) size,
              if (brand.isNotEmpty) brand,
            ].join(' • ');
            final imageUrl = item['imageUrl'] as String?;
            final productData = <String, dynamic>{
              ...item,
              'image': Icons.shopping_bag,
            };

            return Card(
              child: ListTile(
                leading: _historyImage(imageUrl),
                title: Text(item['name'] as String? ?? 'Unknown product'),
                subtitle: Text(details),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    AppRoutes.productDetails,
                    arguments: productData,
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildResults() {
    if (_loading && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_results.isEmpty) {
      final message = _error ??
          (_controller.text.trim().isEmpty
              ? 'Search for a product or scan its barcode.'
              : 'Tap search to see results.');
      return Center(
        child: Text(message),
      );
    }

    return ListView.builder(
      itemCount: _results.length,
      itemBuilder: (context, index) {
        final product = _results[index];
        final name = product.productName ?? 'Unknown product';
        final brand = product.brands ?? '';
        final quantity = product.quantity ?? '';
        final subtitle = <String>[
          if (quantity.isNotEmpty) quantity,
          if (brand.isNotEmpty) brand,
        ].join(' • ');

        return Card(
          child: ListTile(
            leading: _productImage(product),
            title: Text(name),
            subtitle: Text(subtitle),
            trailing: IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => _openProduct(product),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    final showingHistory = _controller.text.trim().isEmpty && !_loading;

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              onChanged: (_) {
                ++_requestId;
                setState(() {
                  _loading = false;
                  _error = null;
                  _results = [];
                });
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search products by name',
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: _scanBarcode,
                    ),
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: _search,
                    ),
                  ],
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              showingHistory ? 'Recent searches' : 'Search Results',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: showingHistory
                  ? _buildRecentSearches()
                  : _buildResults()
            ),
          ],
        ),
      ),
    );
  }
}
