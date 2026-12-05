import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingItem {
  final String id;
  final String name;
  final int quantity;
  final bool purchased;

  const ShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    this.purchased = false,
  });

  factory ShoppingItem.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document,
      ) {
    final data = document.data()!;

    return ShoppingItem(
      id: document.id,
      name: data['name'] as String,
      quantity: (data['quantity'] as num).toInt(),
      purchased: data['purchased'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'quantity': quantity,
      'purchased': purchased,
    };
  }
}