import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../models/shopping_item.dart';
import '../../services/firestore_service.dart';
import '../history/history_data_source.dart';

abstract class ShoppingListDataSource {
  Stream<List<ShoppingItem>> watchItems();

  Future<void> addItem(ShoppingItem item);

  Future<void> updatePurchased(String id, bool purchased);

  Future<void> updateQuantity(String id, int quantity);

  Future<void> deleteItem(String id);
}

class FireStoneShoppingListDataSource implements ShoppingListDataSource {
  final FirestoreService _service = FirestoreService();

  @override
  Stream<List<ShoppingItem>> watchItems() {
    return _service.shoppingList.snapshots().map(
      (snapshot) => snapshot.docs.map(ShoppingItem.fromFirestore).toList(),
    );
  }

  @override
  Future<void> addItem(ShoppingItem item) async {
    final shoppingList = _service.shoppingList;
    final uid = shoppingList.parent!.id;

    await shoppingList.add({
      ...item.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    try {
      await historyDataSource.addHistory({
        'name': item.name,
        'activity': 'Added',
        'details': 'Added to shopping list',
        'quantity': item.quantity.toString(),
      }, uid: uid);
    } catch (error) {
      debugPrint('Unable to save history: $error');
    }
  }

  @override
  Future<void> updatePurchased(String id, bool purchased) async {
    await _service.shoppingList.doc(id).update({'purchased': purchased});
  }

  @override
  Future<void> updateQuantity(String id, int quantity) async {
    if (quantity < 1) {
      throw ArgumentError('Quantity must be at least 1.');
    }

    await _service.shoppingList.doc(id).update({'quantity': quantity});
  }

  @override
  Future<void> deleteItem(String id) async {
    await _service.shoppingList.doc(id).delete();
  }
}

final ShoppingListDataSource shoppingListDataSource =
    FireStoneShoppingListDataSource();
