import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';

class HistoryDataSource {
  final FirestoreService _service = FirestoreService();

  // Retrieves history whenever the data changes
  Stream<List<Map<String, String>>> watchHistory({required String uid}) {
    return _service
        .historyForUser(uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();

            return {
              'id': doc.id,
              'name': data['name']?.toString() ?? '',
              'activity': data['activity']?.toString() ?? '',
              'details': data['details']?.toString() ?? '',
              'category': data['category']?.toString() ?? 'Unknown',
              'quantity': data['quantity']?.toString() ?? 'Not added',
              'expirationDate':
                  data['expirationDate']?.toString() ?? 'Not added',
              'icon': data['icon']?.toString() ?? '🛒',
            };
          }).toList(),
        );
  }

  // Saves a new activity to history
  Future<void> addHistory(
    Map<String, String> item, {
    required String uid,
  }) async {
    await _service.historyForUser(uid).add({
      ...item,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Deletes an individual history item
  Future<void> deleteHistory(String id, {required String uid}) async {
    await _service.historyForUser(uid).doc(id).delete();
  }

  // Clears all history items
  Future<void> clearHistory({required String uid}) async {
    final history = _service.historyForUser(uid);
    final snapshot = await history.get();

    for (final doc in snapshot.docs) {
      await _service.historyForUser(uid).doc(doc.id).delete();
    }
  }
}

final historyDataSource = HistoryDataSource();
