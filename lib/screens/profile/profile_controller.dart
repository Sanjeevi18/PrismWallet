import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileController extends GetxController {
  var isLoading = true.obs;
  var userName = ''.obs;
  var userEmail = ''.obs;
  var userPhone = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchUserData();
  }

  Future<void> fetchUserData() async {
    try {
      isLoading.value = true;
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        userEmail.value = user.email ?? 'No Email';

        // Fetch additional details created during registration from Firestore
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (doc.exists) {
          var data = doc.data() as Map<String, dynamic>;
          userName.value = data['displayName'] ?? 'User';
          userPhone.value = data['phoneNumber'] ?? 'Not Provided';
        }
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load profile data');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed('/auth'); // Route back to login screen
  }
}
