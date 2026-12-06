import 'package:flutter/material.dart';
import '../product_search/product_search_screen.dart';
import '../../models/shopping_item.dart';
import 'shopping_list_data_source.dart';
import '../../models/product_search_mode.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_drawer.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  // Filters (all, toBuy, purchased) for the shopping list
  static const List<String> filters = [
    'All',
    'To Buy',
    'Purchased',
  ];

  final _items = shoppingListDataSource.watchItems();

  String currentFilter = 'All';

  int getFilterCounts(
      String filter,
      List<ShoppingItem> items,
      ) {
    if (filter == 'To Buy') {
      return items.where((item) => !item.purchased).length;
    } else if (filter == 'Purchased') {
      return items.where((item) => item.purchased).length;
    }

    return items.length;
  }

  // ADD
  Future<void> _showAddItemDialog() async {
    String name = '';
    String quantity = '1';

    final formKey = GlobalKey<FormState>();

    final item = await showDialog<ShoppingItem>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add an Item'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Item name',
                  ),
                  onChanged: (value) => name = value,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter an item name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: '1',
                  decoration: const InputDecoration(
                    labelText: 'Quantity',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) => quantity = value,
                  validator: (value) {
                    final number = int.tryParse(value ?? '');

                    if (number == null || number < 1) {
                      return 'Enter a valid quantity';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                Navigator.pop(
                  dialogContext,
                  ShoppingItem(
                    id: '',
                    name: name.trim(),
                    quantity: int.parse(quantity),
                    purchased: false,
                  ),
                );
              },
              child: const Text('Add Item'),
            ),
          ],
        );
      },
    );

    if (item == null || !mounted) return;

    try {
      await shoppingListDataSource.addItem(item);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.name} added to shopping list'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to add shopping item.'),
        ),
      );
    }
  }
  // END ADD

  // UPDATE
  Future<void> _updatePurchased(
      ShoppingItem item,
      bool purchased,
      ) async {
    try {
      await shoppingListDataSource.updatePurchased(
        item.id,
        purchased,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update shopping item.'),
        ),
      );
    }
  }

  Future<void> _updateQuantity(
      ShoppingItem item,
      int quantity,
      ) async {
    if (quantity < 1 || item.purchased) return;

    try {
      await shoppingListDataSource.updateQuantity(
        item.id,
        quantity,
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update quantity.'),
        ),
      );
    }
  }
  // END UPDATE

  // DELETE
  Future<void> _deleteItem(ShoppingItem item) async {
    try {
      await shoppingListDataSource.deleteItem(item.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${item.name} removed from shopping list'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to delete shopping item.'),
        ),
      );
    }
  }
  // END DELETE

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Shopping List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ProductSearchScreen(
                    mode: ProductSearchMode.shoppingList,
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showAddItemDialog,
          ),
        ],
      ),
      body: StreamBuilder<List<ShoppingItem>>(
        stream: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load shopping list.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final items = snapshot.data ?? [];

          final filteredItems = items.where((item) {
            if (currentFilter == 'To Buy') {
              return !item.purchased;
            }

            if (currentFilter == 'Purchased') {
              return item.purchased;
            }

            return true;
          }).toList();

          // Display unpurchased items first.
          filteredItems.sort((a, b) {
            if (a.purchased == b.purchased) {
              return a.name.toLowerCase()
                  .compareTo(b.name.toLowerCase());
            }

            return a.purchased ? 1 : -1;
          });

          return Column(
            children: [
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: filters.map((filter) {
                  final selected = currentFilter == filter;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            currentFilter = filter;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: selected
                              ? AppColors.btnGreen
                              : Theme.of(context).colorScheme.surfaceContainerHighest,
                          foregroundColor: selected
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                        child: Text(
                          '$filter (${getFilterCounts(filter, items)})',
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              Expanded(
                child: filteredItems.isEmpty
                    ? Center(
                        child: Text(
                          items.isEmpty
                              ? 'Your shopping list is empty.'
                              : 'No items in this category.',
                        ),
                      )
                    : ListView(
                        children: [
                          if (currentFilter == 'All')
                            ...filteredItems
                                .where((item) => !item.purchased)
                                .map(buildProductRow)
                          else
                            ...filteredItems.map(buildProductRow),
                          if (currentFilter == 'All' &&
                              filteredItems.any((item) => item.purchased)) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              child: Text(
                                'Purchased',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            ...filteredItems
                                .where((item) => item.purchased)
                                .map(buildProductRow),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget buildProductRow(ShoppingItem item) {
    return Padding(
      key: ValueKey(item.id),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Checkbox(
            value: item.purchased,
            activeColor: AppColors.btnGreen,
            onChanged: (value) {
              if (value != null) {
                _updatePurchased(item, value);
              }
            },
          ),
          Expanded(
            child: Opacity(
              opacity: item.purchased ? 0.4 : 1.0,
              child: Text(
                item.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          Opacity(
            opacity: item.purchased ? 0.4 : 1.0,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove),
                  onPressed: item.purchased || item.quantity <= 1
                      ? null
                      : () => _updateQuantity(item, item.quantity - 1),
                ),
                Text('${item.quantity}'),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: item.purchased
                      ? null
                      : () => _updateQuantity(item, item.quantity + 1),
                ),
              ],
            ),
          ),

          IconButton(
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.iconRed,
            ),
            onPressed: () => _deleteItem(item),
          ),
        ],
      ),
    );
  }
}