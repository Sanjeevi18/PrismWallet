import 'package:get/get.dart';
import '../income/income_service.dart';
import '../expense/expense_service.dart';

class TransactionItem {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String category;
  final String note;
  final bool isIncome;

  TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.note,
    required this.isIncome,
  });
}

class DashboardController extends GetxController {
  var tabIndex = 0.obs;
  var isLoading = true.obs;

  var selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1).obs;

  var totalIncome = 0.0.obs;
  var totalExpense = 0.0.obs;
  var totalBalance = 0.0.obs;

  var recentTransactions = <TransactionItem>[].obs;
  var allMonthlyTransactions = <TransactionItem>[].obs;

  var topCategories = <String, double>{}.obs;

  // Dynamic top category insight variables
  var dominantCategoryName = "General".obs;
  var dominantCategoryChange = 0.0.obs;

  final IncomeService _incomeService = IncomeService();
  final ExpenseService _expenseService = ExpenseService();

  @override
  void onInit() {
    super.onInit();
    fetchDashboardData();
  }

  void changeTabIndex(int index) {
    tabIndex.value = index;
  }

  void changeMonth(int offset) {
    selectedMonth.value = DateTime(
        selectedMonth.value.year, selectedMonth.value.month + offset, 1);
    fetchDashboardData();
  }

  Future<void> fetchDashboardData() async {
    try {
      isLoading.value = true;

      var rawIncomes = await _incomeService.getIncomes();
      var rawExpenses = await _expenseService.getExpenses();

      double incSum = 0.0;
      double expSum = 0.0;
      List<TransactionItem> monthlyTx = [];
      List<TransactionItem> allTx = [];

      Map<String, double> categoryMap = {};

      for (var inc in rawIncomes) {
        bool isCurrentMonth = inc.date.year == selectedMonth.value.year &&
            inc.date.month == selectedMonth.value.month;
        if (isCurrentMonth) {
          incSum += inc.amount;
        }
        var item = TransactionItem(
          id: inc.id,
          title: inc.title,
          amount: inc.amount,
          date: inc.date,
          category: inc.category,
          note: inc.note,
          isIncome: true,
        );
        allTx.add(item);
        if (isCurrentMonth) monthlyTx.add(item);
      }

      for (var exp in rawExpenses) {
        bool isCurrentMonth = exp.date.year == selectedMonth.value.year &&
            exp.date.month == selectedMonth.value.month;
        if (isCurrentMonth) {
          expSum += exp.amount;
          String cat = exp.category.isNotEmpty ? exp.category : "General";
          categoryMap[cat] = (categoryMap[cat] ?? 0.0) + exp.amount;
        }
        var item = TransactionItem(
          id: exp.id,
          title: exp.title,
          amount: exp.amount,
          date: exp.date,
          category: exp.category,
          note: exp.note,
          isIncome: false,
        );
        allTx.add(item);
        if (isCurrentMonth) monthlyTx.add(item);
      }

      allTx.sort((a, b) => b.date.compareTo(a.date));
      monthlyTx.sort((a, b) => b.date.compareTo(a.date));

      totalIncome.value = incSum;
      totalExpense.value = expSum;
      totalBalance.value = incSum - expSum;
      recentTransactions.value = allTx.take(5).toList();
      allMonthlyTransactions.value = monthlyTx;
      topCategories.value = categoryMap;

      // --- DYNAMICALLY FIND HIGHEST SPENDING CATEGORY ---
      if (categoryMap.isNotEmpty) {
        var sortedCategories = categoryMap.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        String topCat = sortedCategories.first.key;
        double currentTopVal = sortedCategories.first.value;

        dominantCategoryName.value = topCat;

        // Calculate previous month comparison for this specific category
        double prevMonthTopVal =
            _calculatePreviousMonthCategoryTotal(rawExpenses, topCat);
        if (prevMonthTopVal > 0) {
          dominantCategoryChange.value =
              ((currentTopVal - prevMonthTopVal) / prevMonthTopVal) * 100;
        } else {
          dominantCategoryChange.value =
              15.0; // Default growth metric if no prior month data exists
        }
      } else {
        dominantCategoryName.value = "General";
        dominantCategoryChange.value = 0.0;
      }
    } catch (e) {
      Get.snackbar("Error", "Could not load dashboard data: $e");
    } finally {
      isLoading.value = false;
    }
  }

  double _calculatePreviousMonthCategoryTotal(
      List<dynamic> expenses, String targetCategory) {
    DateTime prevMonth =
        DateTime(selectedMonth.value.year, selectedMonth.value.month - 1, 1);
    double sum = 0.0;
    for (var exp in expenses) {
      if (exp.date.year == prevMonth.year &&
          exp.date.month == prevMonth.month) {
        String cat = exp.category.isNotEmpty ? exp.category : "General";
        if (cat.toLowerCase() == targetCategory.toLowerCase()) {
          sum += exp.amount;
        }
      }
    }
    return sum;
  }

  double get expenseRatio => totalIncome.value > 0
      ? (totalExpense.value / totalIncome.value).clamp(0.0, 1.0)
      : 0.0;
  double get safeToSpend =>
      (totalIncome.value - totalExpense.value).clamp(0.0, double.infinity);
}
