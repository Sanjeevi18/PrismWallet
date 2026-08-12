import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../income/income_service.dart';
import '../income/income_model.dart';
import '../expense/expense_service.dart';
import '../expense/expense_model.dart';

class ParsedItem {
  String title;
  double amount;
  bool isIncome;
  String category;
  DateTime date;
  bool selected;

  // Extra AI information.
  String vendorName;
  String invoiceNumber;
  String currency;
  double subtotal;
  double tax;
  double totalAmount;
  double paidAmount;
  double dueAmount;
  String paymentStatus;
  double confidence;
  String evidence;

  ParsedItem({
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.date,
    this.selected = true,
    this.vendorName = '',
    this.invoiceNumber = '',
    this.currency = 'INR',
    this.subtotal = 0,
    this.tax = 0,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.dueAmount = 0,
    this.paymentStatus = 'unknown',
    this.confidence = 0,
    this.evidence = '',
  });
}

class AiTransactionResult {
  final String documentType;

  final String title;
  final double transactionAmount;
  final bool isIncome;
  final String category;
  final DateTime date;

  final String vendorName;
  final String invoiceNumber;
  final String currency;

  final double subtotal;
  final double tax;
  final double totalAmount;
  final double paidAmount;
  final double dueAmount;

  final String paymentStatus;
  final double confidence;
  final String evidence;

  AiTransactionResult({
    required this.documentType,
    required this.title,
    required this.transactionAmount,
    required this.isIncome,
    required this.category,
    required this.date,
    required this.vendorName,
    required this.invoiceNumber,
    required this.currency,
    required this.subtotal,
    required this.tax,
    required this.totalAmount,
    required this.paidAmount,
    required this.dueAmount,
    required this.paymentStatus,
    required this.confidence,
    required this.evidence,
  });

  factory AiTransactionResult.fromJson(
    Map<String, dynamic> json,
    String documentType,
  ) {
    return AiTransactionResult(
      documentType: _stringValue(
        json['document_type'],
        documentType,
      ),
      title: _stringValue(
        json['title'],
        'Imported Transaction',
      ),
      transactionAmount: _doubleValue(
        json['transaction_amount'],
      ),
      isIncome: json['is_income'] == true,
      category: _stringValue(
        json['category'],
        'Other Expense',
      ),
      date: _parseDate(
        json['date'],
      ),
      vendorName: _stringValue(
        json['vendor_name'],
        '',
      ),
      invoiceNumber: _stringValue(
        json['invoice_number'],
        '',
      ),
      currency: _stringValue(
        json['currency'],
        'INR',
      ),
      subtotal: _doubleValue(
        json['subtotal'],
      ),
      tax: _doubleValue(
        json['tax'],
      ),
      totalAmount: _doubleValue(
        json['total_amount'],
      ),
      paidAmount: _doubleValue(
        json['paid_amount'],
      ),
      dueAmount: _doubleValue(
        json['due_amount'],
      ),
      paymentStatus: _stringValue(
        json['payment_status'],
        'unknown',
      ),
      confidence: _doubleValue(
        json['confidence'],
      ),
      evidence: _stringValue(
        json['evidence'],
        '',
      ),
    );
  }

  static String _stringValue(
    dynamic value,
    String fallback,
  ) {
    if (value == null) {
      return fallback;
    }

    final valueString = value.toString().trim();

    if (valueString.isEmpty) {
      return fallback;
    }

    return valueString;
  }

  static double _doubleValue(
    dynamic value,
  ) {
    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
          value.toString().replaceAll(',', '').trim(),
        ) ??
        0;
  }

  static DateTime _parseDate(
    dynamic value,
  ) {
    if (value == null) {
      return DateTime.now();
    }

    final text = value.toString().trim();

    final parsed = DateTime.tryParse(text);

    return parsed ?? DateTime.now();
  }
}

class DocumentScannerView extends StatefulWidget {
  const DocumentScannerView({super.key});

  @override
  State<DocumentScannerView> createState() => _DocumentScannerViewState();
}

class _DocumentScannerViewState extends State<DocumentScannerView> {
  bool isProcessing = false;
  bool isSaving = false;

  String? selectedFileName;
  String? selectedFileType;

  List<ParsedItem> extractedTransactions = [];

  final IncomeService _incomeService = IncomeService();

  final ExpenseService _expenseService = ExpenseService();

  // ============================================================
  // AI CONFIGURATION
  // ============================================================

  static const String _aiModel = 'gemini-3.6-flash';

  // Gemini inline multimodal request size should be kept
  // within the supported limit.
  static const int _maxInlineFileBytes = 20 * 1024 * 1024;

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFF0F172A);

    final selectedTransactions =
        extractedTransactions.where((item) => item.selected).toList();

    final incomeTransactions =
        selectedTransactions.where((item) => item.isIncome).toList();

    final expenseTransactions =
        selectedTransactions.where((item) => !item.isIncome).toList();

    final incomeTotal = incomeTransactions.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );

    final expenseTotal = expenseTransactions.fold<double>(
      0,
      (sum, item) => sum + item.amount,
    );

    return SafeArea(
      top: false,
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Document Scanner',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Upload your invoice, bill, receipt, or bank statement and let AI extract the transaction.',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            _buildUploadCard(),
            if (selectedFileName != null) ...[
              const SizedBox(height: 10),
              _buildSelectedFileCard(),
            ],
            const SizedBox(height: 14),
            Expanded(
              child: _buildMainContent(
                selectedTransactions: selectedTransactions,
                incomeTotal: incomeTotal,
                expenseTotal: expenseTotal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // UPLOAD CARD
  // ============================================================

  Widget _buildUploadCard() {
    final disabled = isProcessing || isSaving;

    return GestureDetector(
      onTap: disabled ? null : _pickDocument,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: disabled ? 0.6 : 1.0,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 20,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  color: const Color(
                    0xFF6366F1,
                  ).withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Color(0xFF6366F1),
                  size: 31,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Upload Document',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'AI supports PDF, JPG, JPEG and PNG',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF6366F1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Choose Document',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SELECTED FILE CARD
  // ============================================================

  Widget _buildSelectedFileCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(
                0xFF6366F1,
              ).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.description_rounded,
              color: Color(0xFF6366F1),
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              selectedFileName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: Color(0xFF334155),
              ),
            ),
          ),
          if (selectedFileType != null)
            Container(
              margin: const EdgeInsets.only(
                left: 8,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                selectedFileType!.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF6366F1),
                  fontWeight: FontWeight.w800,
                  fontSize: 9,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // MAIN CONTENT
  // ============================================================

  Widget _buildMainContent({
    required List<ParsedItem> selectedTransactions,
    required double incomeTotal,
    required double expenseTotal,
  }) {
    if (isProcessing) {
      return _buildProcessingView();
    }

    if (extractedTransactions.isEmpty) {
      return _buildEmptyView();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTransactionHeader(
          selectedTransactions.length,
          extractedTransactions.length,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _buildTransactionList(),
        ),
        const SizedBox(height: 10),
        _buildSummaryCard(
          selectedTransactions: selectedTransactions,
          incomeTotal: incomeTotal,
          expenseTotal: expenseTotal,
        ),
        const SizedBox(height: 10),
        _buildSaveButton(),
        const SizedBox(height: 8),
      ],
    );
  }

  // ============================================================
  // PROCESSING VIEW
  // ============================================================

  Widget _buildProcessingView() {
    return const Center(
      child: SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Color(0xFF6366F1),
              strokeWidth: 3,
            ),
            SizedBox(height: 18),
            Text(
              'AI is reading the document...',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
                fontSize: 15,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Finding amount, date, vendor, category and payment details',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY VIEW
  // ============================================================

  Widget _buildEmptyView() {
    return Center(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.document_scanner_outlined,
                size: 38,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No transactions found',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Upload an invoice, receipt, bill, or bank statement.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TRANSACTION HEADER
  // ============================================================

  Widget _buildTransactionHeader(
    int selectedCount,
    int totalCount,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            'Extracted Transactions ($totalCount)',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        const SizedBox(width: 6),
        TextButton(
          onPressed: isSaving ? null : _selectAll,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
            ),
          ),
          child: const Text(
            'Select All',
            style: TextStyle(
              color: Color(0xFF6366F1),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
        TextButton(
          onPressed: isSaving ? null : _clearAll,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
            ),
          ),
          child: const Text(
            'Clear',
            style: TextStyle(
              color: Color(0xFF6366F1),
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // TRANSACTION LIST
  // ============================================================

  Widget _buildTransactionList() {
    return Scrollbar(
      thickness: 3,
      radius: const Radius.circular(10),
      child: ListView.builder(
        key: const PageStorageKey<String>(
          'document_scanner_transaction_list',
        ),
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.only(
          top: 2,
          bottom: 4,
          right: 2,
        ),
        itemCount: extractedTransactions.length,
        itemBuilder: (context, index) {
          return _buildTransactionCard(
            index,
            key: ValueKey(
              '${extractedTransactions[index].date.millisecondsSinceEpoch}'
              '_${extractedTransactions[index].amount}'
              '_$index',
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // TRANSACTION CARD
  // ============================================================

  Widget _buildTransactionCard(
    int index, {
    Key? key,
  }) {
    final tx = extractedTransactions[index];

    final color =
        tx.isIncome ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    final backgroundColor =
        tx.selected ? Colors.white : const Color(0xFFF8FAFC);

    return Container(
      key: key,
      margin: const EdgeInsets.only(
        bottom: 8,
        right: 2,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: tx.selected
              ? color.withValues(
                  alpha: 0.28,
                )
              : const Color(
                  0xFFE2E8F0,
                ),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.025,
            ),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: isSaving
            ? null
            : () {
                setState(() {
                  tx.selected = !tx.selected;
                });
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: Checkbox(
                      value: tx.selected,
                      activeColor: color,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      onChanged: isSaving
                          ? null
                          : (value) {
                              setState(
                                () {
                                  tx.selected = value ?? false;
                                },
                              );
                            },
                    ),
                  ),
                  const SizedBox(
                    width: 7,
                  ),
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(
                        alpha: 0.10,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      tx.isIncome
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: color,
                      size: 19,
                    ),
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tx.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: Color(
                              0xFF0F172A,
                            ),
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(
                          height: 4,
                        ),
                        Text(
                          _formatDate(
                            tx.date,
                          ),
                          style: const TextStyle(
                            color: Color(
                              0xFF64748B,
                            ),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(
                          height: 5,
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(
                                  alpha: 0.10,
                                ),
                                borderRadius: BorderRadius.circular(
                                  5,
                                ),
                              ),
                              child: Text(
                                tx.isIncome ? 'Income' : 'Expense',
                                style: TextStyle(
                                  color: color,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(
                              width: 6,
                            ),
                            Flexible(
                              child: Text(
                                tx.category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(
                                    0xFF64748B,
                                  ),
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 105,
                    ),
                    child: Text(
                      '${tx.isIncome ? '+' : '-'} ₹${tx.amount.toStringAsFixed(2)}',
                      maxLines: 2,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),

              // ------------------------------------------------
              // AI INFORMATION
              // ------------------------------------------------

              const SizedBox(
                height: 8,
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(
                  9,
                ),
                decoration: BoxDecoration(
                  color: const Color(
                    0xFFF8FAFC,
                  ),
                  borderRadius: BorderRadius.circular(
                    10,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          size: 13,
                          color: Color(
                            0xFF6366F1,
                          ),
                        ),
                        const SizedBox(
                          width: 5,
                        ),
                        Text(
                          'AI confidence ${(_clampConfidence(tx.confidence) * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: Color(
                              0xFF6366F1,
                            ),
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        if (tx.paymentStatus != 'unknown')
                          Text(
                            _formatPaymentStatus(
                              tx.paymentStatus,
                            ),
                            style: const TextStyle(
                              color: Color(
                                0xFF64748B,
                              ),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                    if (tx.vendorName.isNotEmpty) ...[
                      const SizedBox(
                        height: 5,
                      ),
                      Text(
                        tx.vendorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(
                            0xFF475569,
                          ),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (tx.invoiceNumber.isNotEmpty) ...[
                      const SizedBox(
                        height: 3,
                      ),
                      Text(
                        'Invoice: ${tx.invoiceNumber}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(
                            0xFF94A3B8,
                          ),
                          fontSize: 9,
                        ),
                      ),
                    ],
                    if (tx.evidence.isNotEmpty) ...[
                      const SizedBox(
                        height: 5,
                      ),
                      Text(
                        tx.evidence,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(
                            0xFF64748B,
                          ),
                          fontSize: 9,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // SUMMARY
  // ============================================================

  Widget _buildSummaryCard({
    required List<ParsedItem> selectedTransactions,
    required double incomeTotal,
    required double expenseTotal,
  }) {
    final incomeCount = selectedTransactions
        .where(
          (e) => e.isIncome,
        )
        .length;

    final expenseCount = selectedTransactions
        .where(
          (e) => !e.isIncome,
        )
        .length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Income Transactions',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$incomeCount',
                style: const TextStyle(
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Expense Transactions',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '$expenseCount',
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(
              vertical: 7,
            ),
            child: Divider(
              height: 1,
              color: Color(0xFFE2E8F0),
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Income Total',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '+ ₹${incomeTotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF10B981),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Expense Total',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '- ₹${expenseTotal.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SAVE BUTTON
  // ============================================================

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: isSaving ? null : _showSaveConfirmation,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6366F1),
          disabledBackgroundColor: const Color(
            0xFF6366F1,
          ).withValues(
            alpha: 0.55,
          ),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              14,
            ),
          ),
        ),
        child: isSaving
            ? const SizedBox(
                width: 21,
                height: 21,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Text(
                'Save Every Transaction',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }

  // ============================================================
  // PICK DOCUMENT
  // ============================================================

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'jpg',
          'jpeg',
          'png',
        ],
        withData: false,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final pickedFile = result.files.single;

      if (pickedFile.path == null) {
        _showError(
          'Unable to access selected file.',
        );
        return;
      }

      final path = pickedFile.path!;

      final extension = path.split('.').last.toLowerCase();

      if (!mounted) {
        return;
      }

      setState(() {
        selectedFileName = pickedFile.name;

        selectedFileType = extension;

        extractedTransactions.clear();

        isProcessing = true;
      });

      await _readDocument(
        path,
        extension,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isProcessing = false;
      });

      _showError(
        'Could not select document.\n$e',
      );
    }
  }

  // ============================================================
  // READ DOCUMENT WITH AI
  // ============================================================

  Future<void> _readDocument(
    String path,
    String extension,
  ) async {
    try {
      final file = File(path);

      if (!await file.exists()) {
        throw Exception(
          'The selected file does not exist.',
        );
      }

      final Uint8List fileBytes = await file.readAsBytes();

      if (fileBytes.isEmpty) {
        throw Exception(
          'The selected file is empty.',
        );
      }

      if (fileBytes.length > _maxInlineFileBytes) {
        throw Exception(
          'This document is larger than 20 MB. '
          'Please upload a smaller PDF/image.',
        );
      }

      final mimeType = _getMimeType(extension);

      final aiResults = await _extractWithAI(
        bytes: fileBytes,
        mimeType: mimeType,
      );

      if (!mounted) {
        return;
      }

      final parsedItems = aiResults.map(
        (result) {
          return ParsedItem(
            title: result.title,
            amount: result.transactionAmount,
            isIncome: result.isIncome,
            category: result.category,
            date: result.date,
            vendorName: result.vendorName,
            invoiceNumber: result.invoiceNumber,
            currency: result.currency,
            subtotal: result.subtotal,
            tax: result.tax,
            totalAmount: result.totalAmount,
            paidAmount: result.paidAmount,
            dueAmount: result.dueAmount,
            paymentStatus: result.paymentStatus,
            confidence: result.confidence,
            evidence: result.evidence,
          );
        },
      ).toList();

      setState(() {
        extractedTransactions = _removeDuplicateParsedItems(
          parsedItems,
        );

        isProcessing = false;
      });

      if (extractedTransactions.isEmpty) {
        _showError(
          'AI read the document but could not identify a valid financial transaction.',
        );
      }
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isProcessing = false;
      });

      _showError(
        'AI document analysis failed.\n${_cleanError(e)}',
      );
    }
  }

  // ============================================================
  // AI EXTRACTION
  // ============================================================

  Future<List<AiTransactionResult>> _extractWithAI({
    required Uint8List bytes,
    required String mimeType,
  }) async {
    final model = _createAiModel();

    final prompt = const TextPart(
      '''
You are the financial document understanding engine for a personal finance app.

Analyze the ENTIRE uploaded document visually and semantically.

The document may be:
- an invoice
- a receipt
- a bill
- a payment receipt
- a bank statement
- a tax invoice
- a service invoice
- an education/training invoice
- a utility bill
- a subscription invoice
- a purchase receipt
- any other financial document

IMPORTANT:

Do NOT assume a fixed layout.

Do NOT depend on one specific label such as:
Total, Grand Total, Amount, Paid, Invoice Date, Net Amount, Amount Due.

Different documents can have completely different labels, table structures, fonts, positions and wording.

Understand the meaning of the document.

========================
TARGET FIELDS
========================

For every real financial transaction identify:

1. title
2. transaction_amount
3. date
4. category
5. income/expense
6. vendor/company
7. invoice number
8. currency
9. subtotal
10. tax
11. total amount
12. paid amount
13. due amount
14. payment status
15. confidence
16. evidence

========================
AMOUNT RULES
========================

This is extremely important.

Do NOT automatically choose:
- subtotal
- tax
- GST
- VAT
- service charge
- discount
- course fee before adjustment

as the transaction amount.

Determine the REAL financial event.

For an invoice:

If the invoice is paid:
transaction_amount = amount actually paid.

If the invoice is partially paid:
transaction_amount = amount actually paid.

If the invoice is unpaid:
transaction_amount = amount the user must pay / final amount due.

If the document is a normal purchase receipt:
transaction_amount = final amount actually charged/paid.

If the document is a bank statement:
transaction_amount = individual transaction amount for each transaction.

If both total and paid amount exist:
distinguish them carefully.

Example:

Subtotal = 500
Tax = 90
Total = 590
Paid = 200
Balance = 390

For this invoice:

subtotal = 500
tax = 90
total_amount = 590
paid_amount = 200
due_amount = 390
transaction_amount = 200
payment_status = partially_paid

========================
DATE RULES
========================

Find the real transaction/invoice/receipt date.

Dates may be written as:

23JUL2026
23 Jul 2026
23 July 2026
23/07/2026
07/23/2026
2026-07-23
Jul 23, 2026

Understand the date from context.

Return date as:

YYYY-MM-DD

========================
CATEGORY RULES
========================

Choose the most useful personal-finance category.

Examples:

salary -> Salary

refund -> Refund

course/training/college/AWS/CCNA/Python/
Linux/DevOps/education -> Education

Amazon/Flipkart/Myntra/shopping -> Shopping

restaurant/food/Swiggy/Zomato -> Food

Uber/Ola/Rapido/taxi -> Transport

electricity/internet/water -> Utilities

rent -> Rent

doctor/hospital/pharmacy/medical -> Healthcare

insurance -> Insurance

software/SaaS/cloud subscription -> Software

hotel/flight/travel agency -> Travel

office supplies/business service -> Office or Professional Services

government charges/taxes -> Government or Taxes

bank fees/service charges -> Bank Charges

========================
INCOME RULES
========================

is_income = true ONLY when the document represents money coming to the user.

Examples:
salary received
refund received
customer payment received
interest received
dividend received

Normal invoices, receipts and bills should normally be expenses.

========================
MULTIPLE TRANSACTIONS
========================

If the document is a bank statement and contains multiple transactions:
return each transaction separately.

If the document is a single invoice/receipt:
normally return one transaction.

Do not create duplicate transactions.

========================
NO FABRICATION
========================

Never invent:
- invoice number
- amount
- date
- vendor
- tax
- payment status

When a field is not available:
- string -> ""
- number -> 0

========================
CONFIDENCE
========================

confidence must be from 0 to 1.

Use:
0.90-1.00 = very clear
0.75-0.89 = reasonably clear
0.50-0.74 = uncertain
below 0.50 = very uncertain

evidence should briefly explain why you selected the transaction amount, date and category.

========================
CRITICAL
========================

Even when the layout is unfamiliar, attempt semantic extraction.

The purpose is NOT merely text matching.

Read the complete document and understand:
- tables
- labels
- numeric relationships
- payment information
- invoice totals
- visual layout

Return ONLY JSON matching the requested schema.
''',
    );

    final filePart = InlineDataPart(
      mimeType,
      bytes,
    );

    final response = await model.generateContent([
      Content.multi([
        prompt,
        filePart,
      ]),
    ]);

    return _parseAiResponse(
      response.text,
    );
  }

  // ============================================================
  // AI MODEL
  // ============================================================

  GenerativeModel _createAiModel() {
    final transactionSchema = Schema.object(
      properties: {
        'document_type': Schema.enumString(
          enumValues: [
            'invoice',
            'receipt',
            'bill',
            'bank_statement',
            'payment_receipt',
            'other',
          ],
        ),
        'title': Schema.string(),
        'transaction_amount': Schema.number(),
        'is_income': Schema.boolean(),
        'category': Schema.enumString(
          enumValues: [
            'Salary',
            'Refund',
            'Education',
            'Shopping',
            'Food',
            'Transport',
            'Utilities',
            'Rent',
            'Healthcare',
            'Insurance',
            'Software',
            'Travel',
            'Office',
            'Professional Services',
            'Government',
            'Taxes',
            'Bank Charges',
            'Other Income',
            'Other Expense',
          ],
        ),
        'date': Schema.string(),
        'vendor_name': Schema.string(),
        'invoice_number': Schema.string(),
        'currency': Schema.string(),
        'subtotal': Schema.number(),
        'tax': Schema.number(),
        'total_amount': Schema.number(),
        'paid_amount': Schema.number(),
        'due_amount': Schema.number(),
        'payment_status': Schema.enumString(
          enumValues: [
            'paid',
            'partially_paid',
            'unpaid',
            'unknown',
          ],
        ),
        'confidence': Schema.number(),
        'evidence': Schema.string(),
      },
    );

    final responseSchema = Schema.object(
      properties: {
        'document_type': Schema.enumString(
          enumValues: [
            'invoice',
            'receipt',
            'bill',
            'bank_statement',
            'payment_receipt',
            'other',
          ],
        ),
        'transactions': Schema.array(
          items: transactionSchema,
        ),
      },
    );

    final generationConfig = GenerationConfig(
      responseMimeType: 'application/json',
      responseSchema: responseSchema,
      temperature: 0.1,
      maxOutputTokens: 4096,
    );

    return FirebaseAI.googleAI().generativeModel(
      model: _aiModel,
      generationConfig: generationConfig,
    );
  }

  // ============================================================
  // PARSE AI JSON
  // ============================================================

  List<AiTransactionResult> _parseAiResponse(
    String? responseText,
  ) {
    if (responseText == null || responseText.trim().isEmpty) {
      throw Exception(
        'AI returned an empty response.',
      );
    }

    String cleaned = responseText.trim();

    // Safety: remove markdown JSON fences.
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(
            RegExp(
              r'^```(?:json)?',
              caseSensitive: false,
            ),
            '',
          )
          .replaceFirst(
            RegExp(r'```$'),
            '',
          )
          .trim();
    }

    dynamic decoded;

    try {
      decoded = jsonDecode(cleaned);
    } catch (_) {
      final firstBrace = cleaned.indexOf('{');

      final lastBrace = cleaned.lastIndexOf('}');

      if (firstBrace == -1 || lastBrace == -1 || lastBrace <= firstBrace) {
        throw Exception(
          'AI returned invalid JSON.',
        );
      }

      final jsonOnly = cleaned.substring(
        firstBrace,
        lastBrace + 1,
      );

      decoded = jsonDecode(jsonOnly);
    }

    if (decoded is! Map<String, dynamic>) {
      throw Exception(
        'AI response is not a JSON object.',
      );
    }

    final documentType = _stringValue(
      decoded['document_type'],
      'other',
    );

    final rawTransactions = decoded['transactions'];

    if (rawTransactions is! List) {
      return [];
    }

    final results = <AiTransactionResult>[];

    for (final raw in rawTransactions) {
      if (raw is! Map) {
        continue;
      }

      final map = Map<String, dynamic>.from(
        raw,
      );

      final result = AiTransactionResult.fromJson(
        map,
        documentType,
      );

      if (_isValidAiResult(
        result,
      )) {
        results.add(result);
      }
    }

    // ----------------------------------------------------------
    // RETRY WITH A DIFFERENT PROMPT IF AI RETURNED NOTHING
    // ----------------------------------------------------------

    if (results.isEmpty) {
      return [];
    }

    return results;
  }

  // ============================================================
  // VALIDATE AI RESULT
  // ============================================================

  bool _isValidAiResult(
    AiTransactionResult result,
  ) {
    if (result.transactionAmount <= 0) {
      return false;
    }

    if (result.confidence < 0 || result.confidence > 1) {
      return false;
    }

    if (result.date.year < 2000 || result.date.year > 2100) {
      return false;
    }

    return true;
  }

  // ============================================================
  // REMOVE DUPLICATE PARSED ITEMS
  // ============================================================

  List<ParsedItem> _removeDuplicateParsedItems(
    List<ParsedItem> items,
  ) {
    final result = <ParsedItem>[];

    final seen = <String>{};

    for (final item in items) {
      final key = '${item.date.year}-'
          '${item.date.month}-'
          '${item.date.day}|'
          '${item.amount.toStringAsFixed(2)}|'
          '${item.title.toLowerCase()}|'
          '${item.isIncome}';

      if (seen.add(key)) {
        result.add(item);
      }
    }

    return result;
  }

  // ============================================================
  // SELECT ALL
  // ============================================================

  void _selectAll() {
    setState(() {
      for (final item in extractedTransactions) {
        item.selected = true;
      }
    });
  }

  // ============================================================
  // CLEAR ALL
  // ============================================================

  void _clearAll() {
    setState(() {
      for (final item in extractedTransactions) {
        item.selected = false;
      }
    });
  }

  // ============================================================
  // SAVE CONFIRMATION
  // ============================================================

  Future<void> _showSaveConfirmation() async {
    final selected = extractedTransactions
        .where(
          (item) => item.selected,
        )
        .toList();

    if (selected.isEmpty) {
      _showError(
        'Please select at least one transaction.',
      );
      return;
    }

    final incomeCount = selected
        .where(
          (item) => item.isIncome,
        )
        .length;

    final expenseCount = selected
        .where(
          (item) => !item.isIncome,
        )
        .length;

    final incomeTotal = selected
        .where(
          (item) => item.isIncome,
        )
        .fold<double>(
          0,
          (sum, item) => sum + item.amount,
        );

    final expenseTotal = selected
        .where(
          (item) => !item.isIncome,
        )
        .fold<double>(
          0,
          (sum, item) => sum + item.amount,
        );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              20,
            ),
          ),
          title: const Text(
            'Save Transactions?',
            style: TextStyle(
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _confirmationRow(
                'Income',
                '$incomeCount transactions',
                '+ ₹${incomeTotal.toStringAsFixed(2)}',
                const Color(
                  0xFF10B981,
                ),
              ),
              const SizedBox(
                height: 14,
              ),
              _confirmationRow(
                'Expense',
                '$expenseCount transactions',
                '- ₹${expenseTotal.toStringAsFixed(2)}',
                const Color(
                  0xFFEF4444,
                ),
              ),
              const SizedBox(
                height: 18,
              ),
              const Text(
                'Selected transactions will be saved to your Income or Expense collection.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(
                    0xFF64748B,
                  ),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'Cancel',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(
                  0xFF6366F1,
                ),
                foregroundColor: Colors.white,
              ),
              child: const Text(
                'OK, Save All',
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _saveTransactions(
        selected,
      );
    }
  }

  // ============================================================
  // CONFIRMATION ROW
  // ============================================================

  Widget _confirmationRow(
    String title,
    String count,
    String amount,
    Color color,
  ) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(
                height: 3,
              ),
              Text(
                count,
                style: const TextStyle(
                  color: Color(
                    0xFF64748B,
                  ),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SAVE TRANSACTIONS
  // ============================================================

  Future<void> _saveTransactions(
    List<ParsedItem> selected,
  ) async {
    if (selected.isEmpty) {
      return;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    int incomeSaved = 0;
    int expenseSaved = 0;

    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;

      for (int i = 0; i < selected.length; i++) {
        final tx = selected[i];

        final id = '${timestamp}_${i}_${Random().nextInt(999999)}';

        final note = _buildTransactionNote(tx);

        if (tx.isIncome) {
          final incomeModel = IncomeModel(
            id: id,
            title: tx.title,
            amount: tx.amount,
            date: tx.date,
            category: tx.category,
            note: note,
          );

          await _incomeService.addIncome(
            incomeModel,
          );

          incomeSaved++;
        } else {
          final expenseModel = ExpenseModel(
            id: id,
            title: tx.title,
            amount: tx.amount,
            date: tx.date,
            category: tx.category,
            note: note,
          );

          await _expenseService.addExpense(
            expenseModel,
          );

          expenseSaved++;
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        isSaving = false;
      });

      Get.snackbar(
        'Saved Successfully',
        '$incomeSaved income and '
            '$expenseSaved expense transaction(s) saved.',
        backgroundColor: const Color(0xFF10B981),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(
          seconds: 4,
        ),
      );

      setState(() {
        extractedTransactions.clear();
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isSaving = false;
      });

      Get.snackbar(
        'Save Failed',
        _cleanError(e),
        backgroundColor: const Color(0xFFEF4444),
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(
          seconds: 5,
        ),
      );
    }
  }

  // ============================================================
  // TRANSACTION NOTE
  // ============================================================

  String _buildTransactionNote(
    ParsedItem tx,
  ) {
    final parts = <String>[];

    parts.add(
      'Imported from ${selectedFileName ?? 'document'}',
    );

    if (tx.vendorName.trim().isNotEmpty) {
      parts.add(
        'Vendor: ${tx.vendorName}',
      );
    }

    if (tx.invoiceNumber.trim().isNotEmpty) {
      parts.add(
        'Invoice: ${tx.invoiceNumber}',
      );
    }

    if (tx.paymentStatus.trim().isNotEmpty && tx.paymentStatus != 'unknown') {
      parts.add(
        'Payment: ${_formatPaymentStatus(tx.paymentStatus)}',
      );
    }

    if (tx.evidence.trim().isNotEmpty) {
      parts.add(
        'AI evidence: ${tx.evidence}',
      );
    }

    return parts.join(' | ');
  }

  // ============================================================
  // MIME TYPE
  // ============================================================

  String _getMimeType(
    String extension,
  ) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';

      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';

      case 'png':
        return 'image/png';

      default:
        throw Exception(
          'Unsupported document type: .$extension',
        );
    }
  }

  // ============================================================
  // PAYMENT STATUS
  // ============================================================

  String _formatPaymentStatus(
    String value,
  ) {
    switch (value) {
      case 'paid':
        return 'Paid';

      case 'partially_paid':
        return 'Partially Paid';

      case 'unpaid':
        return 'Unpaid';

      default:
        return 'Unknown';
    }
  }

  // ============================================================
  // CONFIDENCE
  // ============================================================

  double _clampConfidence(
    double value,
  ) {
    if (value < 0) {
      return 0;
    }

    if (value > 1) {
      return 1;
    }

    return value;
  }

  // ============================================================
  // STRING VALUE
  // ============================================================

  String _stringValue(
    dynamic value,
    String fallback,
  ) {
    if (value == null) {
      return fallback;
    }

    final text = value.toString().trim();

    return text.isEmpty ? fallback : text;
  }

  // ============================================================
  // ERROR CLEANUP
  // ============================================================

  String _cleanError(
    dynamic error,
  ) {
    final value = error.toString();

    return value
        .replaceFirst(
          'Exception: ',
          '',
        )
        .trim();
  }

  // ============================================================
  // DATE FORMAT
  // ============================================================

  String _formatDate(
    DateTime date,
  ) {
    final day = date.day.toString().padLeft(2, '0');

    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // ============================================================
  // ERROR MESSAGE
  // ============================================================

  void _showError(
    String message,
  ) {
    if (!mounted) {
      return;
    }

    Get.snackbar(
      'Document Scanner',
      message,
      backgroundColor: const Color(0xFFEF4444),
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(
        seconds: 5,
      ),
    );
  }
}
