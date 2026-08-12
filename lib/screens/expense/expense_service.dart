import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'expense_model.dart';

class ExpenseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> addExpense(ExpenseModel expense) async {
    final User? user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('expense')
        .doc(expense.id)
        .set(expense.toJson());
  }

  Future<List<ExpenseModel>> getExpenses() async {
    final User? user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    final snapshot = await _db
        .collection('users')
        .doc(user.uid)
        .collection('expense')
        .orderBy('date', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => ExpenseModel.fromJson(doc.data()))
        .toList();
  }

  // --- NEW: Delete Expense from Firestore ---
  Future<void> deleteExpense(String id) async {
    final User? user = _auth.currentUser;
    if (user == null) throw Exception("User not authenticated");

    await _db
        .collection('users')
        .doc(user.uid)
        .collection('expense')
        .doc(id)
        .delete();
  }
}
