import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'auth_service.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();

  // Added Form Key for validation
  final formKey = GlobalKey<FormState>();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final nameController = TextEditingController();

  var isLogin = true.obs;
  var isLoading = false.obs;

  void toggleAuthMode() {
    isLogin.value = !isLogin.value;
  }

  Future<void> submit() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    try {
      isLoading.value = true;

      if (isLogin.value) {
        await _authService.loginWithEmail(email, password);
        isLoading.value = false;
        Get.offAllNamed('/dashboard');
      } else {
        await _authService.registerWithEmail(
          email: email,
          password: password,
          displayName: nameController.text.trim(),
          phoneNumber: phoneController.text.trim(),
        );
        isLoading.value = false;
        Get.offAllNamed('/dashboard');
      }
    } on FirebaseAuthException catch (e) {
      isLoading.value = false;
      Get.snackbar('Auth Error', e.message ?? 'Authentication failed',
          snackPosition: SnackPosition.TOP);
    } catch (e) {
      isLoading.value = false;
      Get.snackbar('Error', e.toString().replaceAll('Exception: ', ''),
          snackPosition: SnackPosition.TOP);
    }
  }
}
