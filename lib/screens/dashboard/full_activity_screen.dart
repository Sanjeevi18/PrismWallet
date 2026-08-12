import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'dashboard_controller.dart';
import 'transaction_detail_view.dart';

class FullActivityScreen extends StatelessWidget {
  const FullActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DashboardController>();
    const textColor = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white, // Clean white with shadow
        elevation: 0,
        centerTitle: true,
        title: Obx(() => Text(
              "Activity - ${DateFormat('MMMM').format(controller.selectedMonth.value)}",
              style: const TextStyle(
                  color: textColor, fontWeight: FontWeight.bold, fontSize: 18),
            )),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: textColor, size: 20),
          onPressed: () => Get.back(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: const Color(0xFFF1F5F9),
            height: 1.0,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.allMonthlyTransactions.isEmpty) {
          return const Center(
            child: Text("No transactions found for this month.",
                style: TextStyle(color: Color(0xFF64748B))),
          );
        }

        return ListView.builder(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(24),
          itemCount: controller.allMonthlyTransactions.length,
          itemBuilder: (context, index) {
            final tx = controller.allMonthlyTransactions[index];
            final amountColor =
                tx.isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444);
            final icon = tx.isIncome
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded;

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
                  border:
                      Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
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
                          Text(
                            DateFormat('MMM dd, yyyy • hh:mm a')
                                .format(tx.date),
                            style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 12,
                                fontWeight: FontWeight.w500),
                          ),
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
          },
        );
      }),
    );
  }
}
