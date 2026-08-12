import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'income_service.dart';
import 'income_model.dart';
import '../dashboard/dashboard_controller.dart';

class IncomeController extends GetxController {
  final IncomeService _incomeService = IncomeService();

  // Magic Input & Voice
  final magicController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  var isListening = false.obs;

  final amountController = TextEditingController();
  final titleController = TextEditingController();
  final noteController = TextEditingController();

  // Date Selection Variable
  var selectedDate = DateTime.now().obs;

  var selectedCategory = 'Salary'.obs;
  var isLoading = false.obs;
  var isFetchingList = true.obs;

  var incomesList = <IncomeModel>[].obs;
  var totalIncome = 0.0.obs;
  var thisMonthIncome = 0.0.obs;

  final List<String> categories = [
    'Salary',
    'Advance',
    'Bonus',
    'Freelance',
    'Business Revenue',
    'Investment',
    'Rental Income',
    'Dividends',
    'Capital Gains',
    'Gift',
    'Refund',
    'Pension',
    'Government Aid',
    'Other'
  ];

  @override
  void onInit() {
    super.onInit();
    fetchIncomes();
    magicController.addListener(_parseMagicInput);
  }

  // --- Voice Control ---
  void toggleListening() async {
    if (!isListening.value) {
      bool available = await _speech.initialize(
        onStatus: (val) => debugPrint('onStatus: $val'),
        onError: (val) => debugPrint('onError: $val'),
      );
      if (available) {
        isListening.value = true;
        _speech.listen(
          onResult: (val) {
            magicController.text = val.recognizedWords;
            _parseMagicInput();
          },
        );
      } else {
        Get.snackbar(
            'Permission Denied', 'Speech recognition is not available.',
            backgroundColor: Colors.redAccent, colorText: Colors.white);
      }
    } else {
      isListening.value = false;
      _speech.stop();
    }
  }

  // --- Smarter Parser ---
  void _parseMagicInput() {
    String input = magicController.text.toLowerCase();

    // 1. Extract Amount
    RegExp amountRegex = RegExp(r'\d+(\.\d+)?');
    Match? match = amountRegex.firstMatch(input);
    if (match != null) {
      amountController.text = match.group(0)!;
    }

    // 2. Extract Category
    bool categoryFound = false;
    for (String category in categories) {
      if (input.contains(category.toLowerCase())) {
        selectedCategory.value = category;
        categoryFound = true;
        break;
      }
    }

    if (!categoryFound) {
      selectedCategory.value = 'Other';
    }

    // 3. Auto-fill Title and Note
    titleController.text = selectedCategory.value;
    noteController.text = magicController.text;
  }

  String getCurrentMonth() {
    return DateFormat('MMMM').format(DateTime.now());
  }

  Future<void> fetchIncomes() async {
    try {
      isFetchingList.value = true;
      final fetchedIncomes = await _incomeService.getIncomes();
      incomesList.assignAll(fetchedIncomes);

      double total = 0.0;
      double monthTotal = 0.0;
      final currentMonth = DateTime.now().month;
      final currentYear = DateTime.now().year;

      for (var inc in fetchedIncomes) {
        total += inc.amount;
        if (inc.date.month == currentMonth && inc.date.year == currentYear) {
          monthTotal += inc.amount;
        }
      }

      totalIncome.value = total;
      thisMonthIncome.value = monthTotal;
    } catch (e) {
      debugPrint("Error fetching incomes: $e");
    } finally {
      isFetchingList.value = false;
    }
  }

  void setCategory(String category) {
    selectedCategory.value = category;
  }

  // --- Update Date ---
  void setDate(DateTime date) {
    selectedDate.value = date;
  }

  Future<void> saveIncome() async {
    final amountText = amountController.text.trim();
    if (amountText.isEmpty) {
      Get.snackbar('Error', 'Please enter an amount',
          snackPosition: SnackPosition.TOP);
      return;
    }

    final double? amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) {
      Get.snackbar('Error', 'Please enter a valid amount',
          snackPosition: SnackPosition.TOP);
      return;
    }

    try {
      isLoading.value = true;
      final String id = const Uuid().v4();

      String finalTitle = titleController.text.trim();
      if (finalTitle.isEmpty) finalTitle = selectedCategory.value;

      final income = IncomeModel(
        id: id,
        title: finalTitle,
        amount: amount,
        category: selectedCategory.value,
        date: selectedDate.value,
        note: noteController.text.trim(),
      );

      await _incomeService.addIncome(income);
      await fetchIncomes();

      // Refresh dashboard to show updated data immediately
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().fetchDashboardData();
      }

      // Reset form fields
      magicController.clear();
      amountController.clear();
      titleController.clear();
      noteController.clear();
      selectedCategory.value = 'Salary';
      selectedDate.value = DateTime.now();

      Get.snackbar('Success', 'Income added successfully',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.9),
          colorText: Colors.white);

      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'Failed to save income',
          snackPosition: SnackPosition.TOP);
    } finally {
      isLoading.value = false;
    }
  }

  // --- NEW: Delete Income Method ---
  Future<void> deleteItem(String id) async {
    try {
      await _incomeService.deleteIncome(id);
      await fetchIncomes();

      // Refresh dashboard to show updated data immediately
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().fetchDashboardData();
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete income entry',
          snackPosition: SnackPosition.TOP);
    }
  }

  @override
  void onClose() {
    magicController.dispose();
    amountController.dispose();
    titleController.dispose();
    noteController.dispose();
    _speech.cancel();
    super.onClose();
  }
}
