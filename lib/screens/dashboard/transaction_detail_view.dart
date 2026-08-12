import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class TransactionDetailView extends StatelessWidget {
  final String title;
  final double amount;
  final DateTime date;
  final String category;
  final String note;
  final bool isIncome;

  const TransactionDetailView({
    super.key,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    required this.note,
    required this.isIncome,
  });

  @override
  Widget build(BuildContext context) {
    final color = isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    const textColor = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text("Details",
            style: TextStyle(
                color: textColor, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: textColor, size: 24),
          onPressed: () => Get.back(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 24),

            // --- Title ---
            Text(
              title,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 8),

            // --- Amount (NO '+' sign, only Rupee symbol and number) ---
            Text(
              "₹${amount.toStringAsFixed(0)}",
              style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  color: color,
                  letterSpacing: -1.5),
            ),

            const SizedBox(height: 36),
            Container(height: 1, color: const Color(0xFFF1F5F9)),

            // --- Minimalist Data Rows ---
            _buildInfoRow("Category", category),
            _buildInfoRow(
                "Date", DateFormat('MMM dd, yyyy • hh:mm a').format(date)),

            // Note Section (Handles long smart split text cleanly if present)
            if (note.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Note",
                      style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 15,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Text(
                      note,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 15,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),
            Container(height: 1, color: const Color(0xFFF1F5F9)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
          const SizedBox(width: 24),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 15,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
