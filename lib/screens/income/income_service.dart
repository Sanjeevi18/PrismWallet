import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'income_model.dart';

class IncomeService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Add a new income transaction
  Future<void> addIncome(IncomeModel income) async {
    final User? user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('income')
        .doc(income.id)
        .set(income.toJson());
  }

  // Fetch all income transactions for the user
  Future<List<IncomeModel>> getIncomes() async {
    final User? user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    final snapshot = await _db
        .collection('users')
        .doc(user.uid)
        .collection('income')
        .orderBy('date', descending: true) // Newest first
        .get();

    return snapshot.docs
        .map((doc) => IncomeModel.fromJson(doc.data()))
        .toList();
  }

  // Delete an income transaction by ID
  Future<void> deleteIncome(String id) async {
    final User? user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('income')
        .doc(id)
        .delete();
  }
}
