import 'package:flutter/material.dart';
import 'package:mobile_devices_project/features/pantry/pantry_data_source.dart';
import 'package:mobile_devices_project/features/shopping_list/shopping_list_data_source.dart';
import '../../models/pantry_item.dart';
import '../../models/shopping_item.dart';
import '../../services/open_food_facts_service.dart';
import '../../theme/app_theme.dart';

class ProductDetailsScreen extends StatefulWidget {
  final String? barcode;
  final Map<String, dynamic>? localProduct;

  const ProductDetailsScreen({super.key, this.barcode, this.localProduct});

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final OpenFoodFactsService _openFoodFactsService = OpenFoodFactsService();
  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _productData;

  @override
  void initState() {
    super.initState();
    if (widget.localProduct != null) {
      final local = widget.localProduct!;
      _productData = {
        'barcode': local['barcode']?.toString().trim().isNotEmpty == true
            ? local['barcode'].toString().trim()
            : 'N/A',
        'name': local['name']?.toString().trim().isNotEmpty == true
            ? local['name'].toString().trim()
            : 'Unknown Product',
        'brand': local['brand']?.toString().trim() ?? '',
        'category': local['category']?.toString().trim().isNotEmpty == true
            ? local['category'].toString().trim()
            : 'General',
        'imageUrl': local['imageUrl']?.toString().trim() ?? '',
        'packageSize': local['size']?.toString().trim() ?? '',
      };
      _isLoading = false;
    } else if (widget.barcode != null && widget.barcode!.trim().isNotEmpty) {
      _fetchProductDetails(widget.barcode!.trim());
    } else {
      _isLoading = false;
      _errorMessage = 'No barcode or product selected.';
    }
  }

  Future<void> _fetchProductDetails(String barcode) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final product = await _openFoodFactsService.getProduct(barcode);
      if (!mounted) return;
      setState(() {
        _productData = product;
        _isLoading = false;
        if (product == null) {
          _errorMessage = 'Product not found in Open Food Facts database.';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Failed to load product details: $e';
      });
    }
  }

  @override
  void dispose() {
    _openFoodFactsService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Product Details')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null || _productData == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.iconRed),
              const SizedBox(height: 16),
              Text(
                _errorMessage ?? 'Unable to load product details.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
                softWrap: true,
              ),
              if (widget.barcode != null && widget.barcode!.trim().isNotEmpty) ...[
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => _fetchProductDetails(widget.barcode!.trim()),
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final product = _productData!;
    final imageUrl = product['imageUrl'] as String?;
    final name = (product['name'] as String?)?.trim().isNotEmpty == true
        ? (product['name'] as String).trim()
        : 'Unknown Product';
    final brand = (product['brand'] as String?)?.trim() ?? '';
    final category = (product['category'] as String?)?.trim().isNotEmpty == true
        ? (product['category'] as String).trim()
        : 'General';
    final packageSize = (product['packageSize'] as String?)?.trim() ?? '';
    final barcode = (product['barcode'] as String?)?.trim().isNotEmpty == true
        ? (product['barcode'] as String).trim()
        : 'N/A';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  height: 200,
                  width: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.image_not_supported,
                    size: 100,
                    color: Colors.grey,
                  ),
                ),
              ),
            )
          else
            const Center(
              child: Icon(Icons.fastfood, size: 100, color: Colors.grey),
            ),
          const SizedBox(height: 24),

          Text(
            name,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            softWrap: true,
          ),
          const SizedBox(height: 8),
          if (brand.isNotEmpty)
            Text(
              brand,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              textAlign: TextAlign.center,
              softWrap: true,
            ),
          const SizedBox(height: 24),

          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _buildInfoRow(Icons.category, 'Category', category),
                  const Divider(height: 24),
                  _buildInfoRow(
                    Icons.straighten,
                    'Package Size',
                    packageSize.isNotEmpty ? packageSize : 'N/A',
                  ),
                  const Divider(height: 24),
                  _buildInfoRow(Icons.qr_code, 'Barcode', barcode),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          FilledButton.icon(
            onPressed: () async {
              try {
                final pantryItem = PantryItem(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  category: category,
                  quantity: 1,
                  unit: 'pcs',
                );

                await pantryDataSource.addItem(pantryItem);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$name added to your pantry!'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                Navigator.pop(context);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to add to pantry: $e'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            icon: const Icon(Icons.add_shopping_cart),
            label: const Text('Add to Pantry'),
          ),
          const SizedBox(height: 16),

          OutlinedButton.icon(
            onPressed: () async {
              try {
                final shoppingItem = ShoppingItem(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: name,
                  quantity: 1,
                );

                await shoppingListDataSource.addItem(shoppingItem);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$name added to your shopping list!'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                Navigator.pop(context);
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to add to shopping list: $e'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            icon: const Icon(Icons.playlist_add),
            label: const Text('Add to Shopping List'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 16),
        Flexible(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 16),
            softWrap: true,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(color: Colors.grey[700], fontSize: 16),
            softWrap: true,
          ),
        ),
      ],
    );
  }
}