import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  CollectionReference<Map<String, dynamic>> get items {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('User must be signed in.');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('items');
  }

  CollectionReference<Map<String, dynamic>> get shoppingList {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('User must be signed in.');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('shoppingList');
  }

  CollectionReference<Map<String, dynamic>> get history {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('User must be signed in.');
    }

    return historyForUser(user.uid);
  }

  CollectionReference<Map<String, dynamic>> historyForUser(String uid) {
    if (FirebaseAuth.instance.currentUser?.uid != uid) {
      throw StateError('Authenticated account has changed.');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('history');
  }


}
