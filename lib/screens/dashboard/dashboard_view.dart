import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'dashboard_controller.dart';
import '../income/income_list_view.dart';
import '../expense/expense_list_view.dart';
import '../profile/profile_view.dart';
import 'full_activity_screen.dart';
import 'transaction_detail_view.dart';
import '../scanner/document_scanner_view.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(DashboardController());
    const scaffoldBg = Color(0xFFF8FAFC);
    const textColor = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: scaffoldBg,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 24,
        title: Obx(() => Text(
              _getAppTitle(controller.tabIndex.value),
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                  letterSpacing: -0.5),
            )),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 24.0),
            child: GestureDetector(
              onTap: () => controller.changeTabIndex(3),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF6366F1).withValues(alpha: 0.1),
                child: const Icon(Icons.person_outline_rounded,
                    color: Color(0xFF6366F1), size: 20),
              ),
            ),
          )
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFFF1F5F9), height: 1.0),
        ),
      ),
      body: Obx(() {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1.0).animate(animation),
                child: child,
              ),
            );
          },
          child: _getTabScreen(controller.tabIndex.value, context, controller),
        );
      }),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _buildFloatingNavBar(controller),
    );
  }

  Widget _getTabScreen(
      int index, BuildContext context, DashboardController controller) {
    switch (index) {
      case 0:
        return KeyedSubtree(
            key: const ValueKey(0),
            child: _buildDashboardContent(context, controller));
      case 1:
        return const KeyedSubtree(key: ValueKey(1), child: IncomeListView());
      case 2:
        return const KeyedSubtree(key: ValueKey(2), child: ExpenseListView());
      case 3:
        return const KeyedSubtree(key: ValueKey(3), child: ProfileView());
      case 4:
        return const KeyedSubtree(
            key: ValueKey(4), child: DocumentScannerView());
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildFloatingNavBar(DashboardController controller) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 100.0, end: 0.0),
      duration: const Duration(milliseconds: 1000),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.translate(offset: Offset(0, value), child: child);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 12))
          ],
        ),
        child: Obx(() => Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(Icons.grid_view_rounded, "Home", 0, controller),
                _buildNavItem(
                    Icons.arrow_upward_rounded, "Income", 1, controller),
                _buildNavItem(
                    Icons.arrow_downward_rounded, "Expense", 2, controller),
                _buildNavItem(
                    Icons.document_scanner_rounded, "Scan", 4, controller),
              ],
            )),
      ),
    );
  }

  Widget _buildNavItem(
      IconData icon, String label, int index, DashboardController controller) {
    final isSelected = controller.tabIndex.value == index;
    const primaryColor = Color(0xFF6366F1);

    return GestureDetector(
      onTap: () => controller.changeTabIndex(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutQuint,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            AnimatedScale(
              scale: isSelected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(icon,
                  color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                  size: 20),
            ),
            if (isSelected) ...[
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12)),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardContent(
      BuildContext context, DashboardController controller) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(
            child: CircularProgressIndicator(color: Color(0xFF6366F1)));
      }

      return ListView(
        physics: const BouncingScrollPhysics(),
        padding:
            const EdgeInsets.only(left: 24, right: 24, top: 8, bottom: 120),
        children: [
          _buildMonthSelector(context, controller),
          const SizedBox(height: 16),
          _buildPremiumBalanceCard(controller),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text("Recent Activity",
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3)),
              GestureDetector(
                onTap: () => Get.to(() => const FullActivityScreen(),
                    transition: Transition.rightToLeft),
                child: Text("View All",
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF6366F1).withValues(alpha: 0.8))),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (controller.recentTransactions.isEmpty)
            const Padding(
                padding: EdgeInsets.only(top: 24, bottom: 24),
                child: Center(
                    child: Text("No transactions yet for this month.",
                        style: TextStyle(color: Color(0xFF64748B)))))
          else
            ...controller.recentTransactions.map((tx) {
              return _buildTransactionTile(
                  tx,
                  tx.isIncome
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  controller);
            }),
          const SizedBox(height: 32),
          const Text("Monthly Analysis",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3)),
          const SizedBox(height: 16),
          _buildCashflowChart(controller),
          const SizedBox(height: 32),
          _buildSmartInsightCard(controller),
          const SizedBox(height: 20),
          _buildExpenseBreakdownCard(controller),
        ],
      );
    });
  }

 Widget _buildSmartInsightCard(DashboardController controller) {
    double diff = controller.dominantCategoryChange.value;
    String catName = controller.dominantCategoryName.value;
    String sign = diff >= 0 ? "+" : "";
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                shape: BoxShape.circle),
            child: const Icon(Icons.lightbulb_rounded,
                color: Color(0xFFF59E0B), size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Smart Insight",
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Text(
                    "$catName spending is $sign${diff.toStringAsFixed(0)}% compared to last month.",
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Color(0xFF0F172A))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpenseBreakdownCard(DashboardController controller) {
    var categories = controller.topCategories;
    double totalExp = controller.totalExpense.value;

    var sortedCats = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    var top3 = sortedCats.take(3).toList();

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 24,
              offset: const Offset(0, 12))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Expense Breakdown",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3)),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                height: 90,
                width: 90,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                        value: totalExp > 0
                            ? (top3.isNotEmpty
                                ? top3.first.value / totalExp
                                : 0.0)
                            : 0.0,
                        strokeWidth: 10,
                        strokeCap: StrokeCap.round,
                        color: const Color(0xFFEF4444),
                        backgroundColor: const Color(0xFFF1F5F9)),
                    Center(
                      child: Text(
                          totalExp > 0 && top3.isNotEmpty
                              ? "${((top3.first.value / totalExp) * 100).toStringAsFixed(0)}%"
                              : "0%",
                          style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: Color(0xFF0F172A))),
                    )
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: top3.isEmpty
                    ? const Text("No expense records found.",
                        style:
                            TextStyle(color: Color(0xFF64748B), fontSize: 13))
                    : Column(
                        children: top3.map((entry) {
                          List<Color> colors = [
                            const Color(0xFFEF4444),
                            const Color(0xFF6366F1),
                            const Color(0xFF10B981)
                          ];
                          int idx = top3.indexOf(entry);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: _BreakdownItemRow(
                                category: entry.key,
                                amount: "₹${entry.value.toStringAsFixed(0)}",
                                color: colors[idx % colors.length]),
                          );
                        }).toList(),
                      ),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthSelector(
      BuildContext context, DashboardController controller) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded,
                color: Color(0xFF0F172A)),
            onPressed: () => controller.changeMonth(-1),
          ),
          GestureDetector(
            onTap: () => _showMonthYearPicker(context, controller),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF6366F1).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Obx(() => Text(
                        DateFormat('MMMM yyyy')
                            .format(controller.selectedMonth.value),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF6366F1)),
                      )),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFF6366F1), size: 20),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF0F172A)),
            onPressed: () => controller.changeMonth(1),
          ),
        ],
      ),
    );
  }

  Future<void> _showMonthYearPicker(
      BuildContext context, DashboardController controller) async {
    int tempYear = controller.selectedMonth.value.year;
    int tempMonth = controller.selectedMonth.value.month;

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24)),
              title: const Center(
                  child: Text("Select Month",
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 18))),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () => setState(() => tempYear--),
                        ),
                        Text(tempYear.toString(),
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A))),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () => setState(() => tempYear++),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: List.generate(12, (index) {
                        final monthIndex = index + 1;
                        final isSelected = monthIndex == tempMonth;
                        return GestureDetector(
                          onTap: () => setState(() => tempMonth = monthIndex),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 65,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF6366F1)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Center(
                              child: Text(
                                DateFormat('MMM')
                                    .format(DateTime(0, monthIndex)),
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    )
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel",
                      style: TextStyle(
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.bold)),
                ),
                ElevatedButton(
                  onPressed: () {
                    controller.selectedMonth.value =
                        DateTime(tempYear, tempMonth, 1);
                    controller.fetchDashboardData();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  child: const Text("Apply",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildCashflowChart(DashboardController controller) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 24,
              offset: const Offset(0, 12))
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            height: 100,
            width: 100,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                    value: 1.0,
                    strokeWidth: 10,
                    color: const Color(0xFF10B981).withValues(alpha: 0.15)),
                Obx(() => CircularProgressIndicator(
                      value: controller.expenseRatio,
                      strokeWidth: 10,
                      strokeCap: StrokeCap.round,
                      color: const Color(0xFFEF4444),
                      backgroundColor: Colors.transparent,
                    )),
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Obx(() => Text(
                            "${(controller.expenseRatio * 100).toStringAsFixed(0)}%",
                            style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                color: Color(0xFF0F172A)),
                          )),
                      const Text("Spent",
                          style: TextStyle(
                              fontSize: 10,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                )
              ],
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Income Covered",
                    style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Obx(() => RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                              text:
                                  "₹${controller.totalExpense.value.toStringAsFixed(0)} ",
                              style: const TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          TextSpan(
                              text:
                                  "/ ₹${controller.totalIncome.value.toStringAsFixed(0)}",
                              style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                const SizedBox(height: 16),
                const Text("Safe to Spend",
                    style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Obx(() => Text(
                      "₹ ${controller.safeToSpend.toStringAsFixed(0)}",
                      style: const TextStyle(
                          color: Color(0xFF10B981),
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5),
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumBalanceCard(DashboardController controller) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFF0F172A).withValues(alpha: 0.03),
              blurRadius: 24,
              offset: const Offset(0, 12))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10)),
                child: const Text("Total Balance",
                    style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Obx(() => Text(
                "₹ ${controller.totalBalance.value.toStringAsFixed(2)}",
                style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.0),
              )),
          const SizedBox(height: 24),
          Container(height: 1, color: const Color(0xFFF1F5F9)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => controller.changeTabIndex(1),
                  behavior: HitTestBehavior.opaque,
                  child: _buildIncomeExpenseColumn(
                      "Income",
                      controller.totalIncome.value,
                      Icons.arrow_upward_rounded,
                      const Color(0xFF10B981)),
                ),
              ),
              Container(width: 1, height: 32, color: const Color(0xFFF1F5F9)),
              Expanded(
                child: GestureDetector(
                  onTap: () => controller.changeTabIndex(2),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16.0),
                    child: _buildIncomeExpenseColumn(
                        "Expense",
                        controller.totalExpense.value,
                        Icons.arrow_downward_rounded,
                        const Color(0xFFEF4444)),
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildIncomeExpenseColumn(
      String label, double amount, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text("₹ ${amount.toStringAsFixed(0)}",
                style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
          ],
        )
      ],
    );
  }

  Widget _buildTransactionTile(
      TransactionItem tx, IconData icon, DashboardController controller) {
    final amountColor =
        tx.isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return GestureDetector(
      onTap: () {
        controller.changeTabIndex(tx.isIncome ? 1 : 2);
        Get.to(
            () => TransactionDetailView(
                  title: tx.title,
                  amount: tx.amount,
                  date: tx.date,
                  category: tx.category,
                  note: tx.note,
                  isIncome: tx.isIncome,
                ),
            transition: Transition.rightToLeft);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                  color: Color(0xFFF8FAFC), shape: BoxShape.circle),
              child: Icon(icon, color: amountColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tx.title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Text(DateFormat('MMM dd, hh:mm a').format(tx.date),
                      style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            Text(
              "₹${tx.amount.toStringAsFixed(0)}",
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: amountColor,
                  letterSpacing: -0.5),
            ),
          ],
        ),
      ),
    );
  }

  String _getAppTitle(int index) {
    switch (index) {
      case 0:
        return "Dashboard";
      case 1:
        return "Income";
      case 2:
        return "Expense";
      case 3:
        return "Profile";
      case 4:
        return "Scanner";
      default:
        return "Prism Wallet";
    }
  }
}

class _BreakdownItemRow extends StatelessWidget {
  final String category;
  final String amount;
  final Color color;

  const _BreakdownItemRow(
      {required this.category, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(category,
                style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                    fontSize: 13)),
          ],
        ),
        Text(amount,
            style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: Color(0xFF0F172A))),
      ],
    );
  }
}
