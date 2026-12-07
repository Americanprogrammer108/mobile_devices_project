import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'history_data_source.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String selectedFilter = 'All';

  late final String? _uid;
  late final Stream<List<Map<String, String>>> historyStream;

  @override
  void initState() {
    super.initState();

    _uid = FirebaseAuth.instance.currentUser?.uid;

    historyStream = _uid == null
        ? Stream.value(<Map<String, String>>[])
        : historyDataSource.watchHistory(uid: _uid);
  }

  bool get _sameAccount =>
      _uid != null && FirebaseAuth.instance.currentUser?.uid == _uid;

  // Confirms and removes an individual history item
  Future<void> removeHistoryItem(Map<String, String> item) async {
    final id = item['id'];

    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove History Item'),
        content: Text(
          'Are you sure you want to remove ${item['name']} from history?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted && _sameAccount) {
      try {
        await historyDataSource.deleteHistory(id, uid: _uid!);
      } catch (error) {
        if (!mounted || !_sameAccount) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to remove history item')),
        );
      }
    }
  }

  // Confirms and clears all history items
  Future<void> clearAllHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All History'),
        content: const Text(
          'Are you sure you want to clear all history? '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted && _sameAccount) {
      try {
        await historyDataSource.clearHistory(uid: _uid!);
      } catch (error) {
        if (!mounted || !_sameAccount) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to clear all history')),
        );
      }
    }
  }

  // This function opens a pop-up displaying additional details about the product
  void showProductDetails(Map<String, String> item) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Product Details'),

          // Displays the selected item/product details through a pop-up
          // The details are the name, category, activity, additional details, quantity, and expiration date of the product
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Displays the icon of the product
              Center(
                child: Text(
                  item['icon'] ?? '🛒',
                  style: const TextStyle(fontSize: 55),
                ),
              ),

              const SizedBox(height: 12),
              // Displays the name of the product
              Center(
                child: Text(
                  item['name'] ?? '',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(height: 20),
              const Divider(),

              // Displays the category of the product
              Text('Category: ${item['category'] ?? 'Unknown'}'),
              const SizedBox(height: 10),

              // Displays the activity of the product
              Text('Activity: ${item['activity'] ?? 'Unknown'}'),
              const SizedBox(height: 10),

              // Displays additional details
              Text(
                'Details: ${item['details']?.isNotEmpty == true ? item['details'] : 'No additional details'}',
              ),
              const SizedBox(height: 10),

              // Displays the quantity of the product
              Text('Quantity: ${item['quantity'] ?? 'Unknown'}'),
              const SizedBox(height: 10),

              // Displays the expiration date of the product
              Text('Expiration Date: ${item['expirationDate'] ?? 'Unknown'}'),
            ],
          ),

          // Closes the pop-up with the "Close" button
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Displays the user's history and activity filters
    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          TextButton(
            onPressed: clearAllHistory,
            child: const Text(
              'Clear All',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // List of options for filters
          SizedBox(
            height: 65,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              children: ['All', 'Searched', 'Scanned', 'Added'].map((filter) {
                final isSelected = selectedFilter == filter;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    selectedColor: AppColors.btnGreen,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                    onSelected: (_) {
                      setState(() {
                        selectedFilter = filter;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: StreamBuilder<List<Map<String, String>>>(
              stream: historyStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final historyItems = snapshot.data!;

                // Filters history based on the selected activity
                final filteredItems = selectedFilter == 'All'
                    ? historyItems
                    : historyItems
                          .where((item) => item['activity'] == selectedFilter)
                          .toList();

                if (filteredItems.isEmpty) {
                  return const Center(child: Text('No history found'));
                }

                return ListView.builder(
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    final details = item['details'] ?? '';

                    return Column(
                      children: [
                        ListTile(
                          leading: Text(
                            item['icon'] ?? '🛒',
                            style: const TextStyle(fontSize: 30),
                          ),
                          title: Text(
                            item['name'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${item['activity'] ?? ''}'
                            '${details.isNotEmpty ? ' · $details' : ''}',
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            tooltip: 'Remove history item',
                            onPressed: () {
                              removeHistoryItem(item);
                            },
                          ),
                          onTap: () {
                            showProductDetails(item);
                          },
                        ),
                        const Divider(height: 1),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
