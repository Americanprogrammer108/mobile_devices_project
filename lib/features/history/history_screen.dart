import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'history_data_source.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String selectedFilter = 'All';

  late final historyStream = historyDataSource.watchHistory();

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
      appBar: AppBar(title: const Text('History')),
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
                          trailing: const Icon(Icons.chevron_right),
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
