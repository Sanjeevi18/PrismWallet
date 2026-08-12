import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'expense_controller.dart';
import 'expense_view.dart';
import '../dashboard/transaction_detail_view.dart';

class ExpenseListView extends StatelessWidget {
  const ExpenseListView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ExpenseController());
    const accentColor = Color(0xFFEF4444);
    const textColor = Color(0xFF0F172A);
    const borderColor = Color(0xFFF1F5F9);

    return Stack(
      children: [
        Obx(() {
          if (controller.isFetchingList.value) {
            return const Center(
                child: CircularProgressIndicator(color: accentColor));
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(
                left: 24, right: 24, top: 24, bottom: 180),
            itemCount: controller.expensesList.isEmpty
                ? 3
                : controller.expensesList.length + 2,
            itemBuilder: (context, index) {
              if (index == 0) {
                return _buildSummaryCard(
                    controller, textColor, borderColor, accentColor);
              }

              if (index == 1) {
                return const Padding(
                  padding: EdgeInsets.only(top: 36, bottom: 16),
                  child: Text("Expense History",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: textColor,
                          letterSpacing: -0.3)),
                );
              }

              if (controller.expensesList.isEmpty) {
                return _buildEmptyState(textColor, accentColor);
              }

              final expense = controller.expensesList[index - 2];
              return _buildExpenseTile(context, controller, expense);
            },
          );
        }),
        Positioned(
          bottom: 110,
          right: 24,
          child: FloatingActionButton.extended(
            onPressed: () => Get.to(() => const ExpenseView(),
                transition: Transition.downToUp),
            backgroundColor: accentColor,
            foregroundColor: Colors.white,
            elevation: 8,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text("Add Expense",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(ExpenseController controller, Color textColor,
      Color borderColor, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
              color: textColor.withValues(alpha: 0.03),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Total Expense",
                    style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text("₹ ${controller.totalExpense.value.toStringAsFixed(0)}",
                    style: TextStyle(
                        color: textColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5)),
              ],
            ),
          ),
          Container(height: 40, width: 1.5, color: borderColor),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("This Month (${controller.getCurrentMonth()})",
                      style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Text(
                      "₹ ${controller.thisMonthExpense.value.toStringAsFixed(0)}",
                      style: TextStyle(
                          color: accentColor,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Color textColor, Color accentColor) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.receipt_long_rounded,
                size: 64, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 16),
            Text("No Expenses Yet",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor)),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => Get.to(() => const ExpenseView(),
                  transition: Transition.downToUp),
              icon: Icon(Icons.add_rounded, color: accentColor),
              label: Text("Log Expense",
                  style: TextStyle(
                      color: accentColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                backgroundColor: accentColor.withValues(alpha: 0.1),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildExpenseTile(
      BuildContext context, ExpenseController controller, dynamic expense) {
    return Dismissible(
      key: Key(expense.id.toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.white, size: 24),
      ),
      confirmDismiss: (direction) async {
        return await Get.dialog(
          AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text("Delete Expense",
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: const Text(
                "Are you sure you want to delete this expense entry?"),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text("Cancel",
                    style: TextStyle(color: Color(0xFF64748B))),
              ),
              ElevatedButton(
                onPressed: () => Get.back(result: true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                child: const Text("Delete"),
              ),
            ],
          ),
        );
      },
      onDismissed: (direction) {
        controller.deleteItem(expense.id);
        Get.snackbar("Deleted", "Expense entry removed successfully",
            backgroundColor: const Color(0xFFEF4444), colorText: Colors.white);
      },
      child: GestureDetector(
        onTap: () {
          Get.bottomSheet(
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(expense.title,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A))),
                  const SizedBox(height: 4),
                  Text("₹${expense.amount.toStringAsFixed(0)}",
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFEF4444))),
                  const SizedBox(height: 24),
                  ListTile(
                    leading: const Icon(Icons.visibility_rounded,
                        color: Color(0xFF6366F1)),
                    title: const Text("View Details",
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Get.back();
                      Get.to(
                        () => TransactionDetailView(
                          title: expense.title,
                          amount: expense.amount,
                          date: expense.date,
                          category: expense.category,
                          note: expense.note,
                          isIncome: false,
                        ),
                        transition: Transition.rightToLeft,
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.edit_rounded,
                        color: Color(0xFFF59E0B)),
                    title: const Text("Edit Expense",
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    onTap: () {
                      Get.back();
                      Get.to(() => const ExpenseView(),
                          transition: Transition.downToUp);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded,
                        color: Color(0xFFEF4444)),
                    title: const Text("Delete Expense",
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFEF4444))),
                    onTap: () async {
                      Get.back();
                      controller.deleteItem(expense.id);
                      Get.snackbar(
                          "Deleted", "Expense entry removed successfully",
                          backgroundColor: const Color(0xFFEF4444),
                          colorText: Colors.white);
                    },
                  ),
                ],
              ),
            ),
          );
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
                child: const Icon(Icons.arrow_downward_rounded,
                    color: Color(0xFFEF4444), size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(expense.title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Color(0xFF0F172A))),
                    const SizedBox(height: 4),
                    Text(DateFormat('MMM dd, yyyy').format(expense.date),
                        style: const TextStyle(
                            color: Color(0xFF94A3B8),
                            fontSize: 12,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              Text("₹${expense.amount.toStringAsFixed(0)}",
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: Color(0xFFEF4444),
                      letterSpacing: -0.5)),
            ],
          ),
        ),
      ),
    );
  }
}
