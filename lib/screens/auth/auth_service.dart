import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<UserCredential> loginWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
        email: email.trim(), password: password.trim());
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
    required String phoneNumber,
  }) async {
    UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password.trim(),
    );

    final User? user = cred.user;

    if (user != null) {
      UserModel userModel = UserModel(
        uid: user.uid,
        email: email.trim(),
        phoneNumber: phoneNumber.trim(),
        displayName: displayName.trim(),
        createdAt: DateTime.now(),
      );

      await _db.collection('users').doc(user.uid).set(userModel.toJson());
    } else {
      throw Exception("User creation failed. Please try again.");
    }

    return cred;
  }
}
