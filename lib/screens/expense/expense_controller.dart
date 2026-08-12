import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'expense_service.dart';
import 'expense_model.dart';
import '../dashboard/dashboard_controller.dart';

class ExpenseController extends GetxController {
  final ExpenseService _expenseService = ExpenseService();

  // Magic Input & Voice
  final magicController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  var isListening = false.obs;

  final amountController = TextEditingController();
  final titleController = TextEditingController();
  final noteController = TextEditingController();

  var selectedDate = DateTime.now().obs;
  var selectedCategory = 'Food & Dining'.obs;

  var isLoading = false.obs;
  var isFetchingList = true.obs;

  var expensesList = <ExpenseModel>[].obs;
  var totalExpense = 0.0.obs;
  var thisMonthExpense = 0.0.obs;

  final List<String> categories = [
    'Food & Dining',
    'Groceries',
    'Rent',
    'Transport',
    'Fuel',
    'Entertainment',
    'Shopping',
    'Bills & Utilities',
    'Health',
    'Travel',
    'Education',
    'Other'
  ];

  @override
  void onInit() {
    super.onInit();
    fetchExpenses();
    magicController.addListener(_parseMagicInput);
  }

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

  void _parseMagicInput() {
    String input = magicController.text.toLowerCase();

    RegExp amountRegex = RegExp(r'\d+(\.\d+)?');
    Match? match = amountRegex.firstMatch(input);
    if (match != null) {
      amountController.text = match.group(0)!;
    }

    bool categoryFound = false;
    for (String category in categories) {
      List<String> keywords =
          category.toLowerCase().split(RegExp(r'\s+&\s+|\s+'));
      for (String word in keywords) {
        if (word.length > 2 && input.contains(word)) {
          selectedCategory.value = category;
          categoryFound = true;
          break;
        }
      }
      if (categoryFound) break;
    }

    if (!categoryFound) selectedCategory.value = 'Other';

    titleController.text = selectedCategory.value;
    noteController.text = magicController.text;
  }

  String getCurrentMonth() {
    return DateFormat('MMMM').format(DateTime.now());
  }

  Future<void> fetchExpenses() async {
    try {
      isFetchingList.value = true;
      final fetchedExpenses = await _expenseService.getExpenses();
      expensesList.assignAll(fetchedExpenses);

      double total = 0.0;
      double monthTotal = 0.0;
      final currentMonth = DateTime.now().month;
      final currentYear = DateTime.now().year;

      for (var exp in fetchedExpenses) {
        total += exp.amount;
        if (exp.date.month == currentMonth && exp.date.year == currentYear) {
          monthTotal += exp.amount;
        }
      }

      totalExpense.value = total;
      thisMonthExpense.value = monthTotal;
    } catch (e) {
      debugPrint("Error fetching expenses: $e");
    } finally {
      isFetchingList.value = false;
    }
  }

  void setCategory(String category) => selectedCategory.value = category;
  void setDate(DateTime date) => selectedDate.value = date;

  Future<void> saveExpense() async {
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

      final expense = ExpenseModel(
        id: id,
        title: finalTitle,
        amount: amount,
        category: selectedCategory.value,
        date: selectedDate.value,
        note: noteController.text.trim(),
      );

      await _expenseService.addExpense(expense);
      await fetchExpenses();

      // Refresh dashboard to show updated data immediately
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().fetchDashboardData();
      }

      magicController.clear();
      amountController.clear();
      titleController.clear();
      noteController.clear();
      selectedCategory.value = 'Food & Dining';
      selectedDate.value = DateTime.now();

      Get.snackbar('Success', 'Expense logged successfully',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.9),
          colorText: Colors.white);

      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'Failed to save expense',
          snackPosition: SnackPosition.TOP);
    } finally {
      isLoading.value = false;
    }
  }

  // --- NEW: Delete Expense Method ---
  Future<void> deleteItem(String id) async {
    try {
      await _expenseService.deleteExpense(id);
      await fetchExpenses();

      // Refresh dashboard to show updated data immediately
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().fetchDashboardData();
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete expense entry',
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
