import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';

class AiExtractedTransaction {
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

  AiExtractedTransaction({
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

  factory AiExtractedTransaction.fromJson(
    Map<String, dynamic> json,
  ) {
    return AiExtractedTransaction(
      documentType: _stringValue(
        json['document_type'],
        'other',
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

    final text = value.toString().trim();

    if (text.isEmpty) {
      return fallback;
    }

    return text;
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

class InvoiceAiService {
  InvoiceAiService();

  static const String _modelName =
      'gemini-3.6-flash';

  static const int maxInlineFileBytes =
      20 * 1024 * 1024;

  // ============================================================
  // PUBLIC API
  // ============================================================

  Future<List<AiExtractedTransaction>> extractFromFile(
    String path,
    String extension,
  ) async {
    final file = File(path);

    if (!await file.exists()) {
      throw Exception(
        'Selected file does not exist.',
      );
    }

    final Uint8List bytes =
        await file.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception(
        'Selected file is empty.',
      );
    }

    if (bytes.length > maxInlineFileBytes) {
      throw Exception(
        'File is larger than 20 MB. '
        'Please select a smaller PDF or image.',
      );
    }

    final mimeType =
        _getMimeType(extension);

    final firstAttempt =
        await _analyzeDocument(
      bytes: bytes,
      mimeType: mimeType,
      retryMode: false,
    );

    if (firstAttempt.isNotEmpty) {
      return firstAttempt;
    }

    // Second, more aggressive attempt.
    final secondAttempt =
        await _analyzeDocument(
      bytes: bytes,
      mimeType: mimeType,
      retryMode: true,
    );

    return secondAttempt;
  }

  // ============================================================
  // AI DOCUMENT ANALYSIS
  // ============================================================

  Future<List<AiExtractedTransaction>>
      _analyzeDocument({
    required Uint8List bytes,
    required String mimeType,
    required bool retryMode,
  }) async {
    final model =
        _createModel();

    final prompt =
        retryMode
            ? _buildRetryPrompt()
            : _buildMainPrompt();

    // IMPORTANT:
    // InlineDataPart requires Uint8List.
    final filePart =
        InlineDataPart(
      mimeType,
      bytes,
    );

    final response =
        await model.generateContent([
      Content.multi([
        prompt,
        filePart,
      ]),
    ]);

    final responseText =
        response.text;

    return _parseResponse(
      responseText,
    );
  }

  // ============================================================
  // AI MODEL
  // ============================================================

  GenerativeModel _createModel() {
    final transactionSchema =
        Schema.object(
      properties: {
        'document_type':
            Schema.enumString(
          enumValues: [
            'invoice',
            'receipt',
            'bill',
            'bank_statement',
            'payment_receipt',
            'other',
          ],
        ),

        'title':
            Schema.string(),

        'transaction_amount':
            Schema.number(),

        'is_income':
            Schema.boolean(),

        'category':
            Schema.enumString(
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

        'date':
            Schema.string(),

        'vendor_name':
            Schema.string(),

        'invoice_number':
            Schema.string(),

        'currency':
            Schema.string(),

        'subtotal':
            Schema.number(),

        'tax':
            Schema.number(),

        'total_amount':
            Schema.number(),

        'paid_amount':
            Schema.number(),

        'due_amount':
            Schema.number(),

        'payment_status':
            Schema.enumString(
          enumValues: [
            'paid',
            'partially_paid',
            'unpaid',
            'unknown',
          ],
        ),

        'confidence':
            Schema.number(),

        'evidence':
            Schema.string(),
      },
    );

    final responseSchema =
        Schema.object(
      properties: {
        'document_type':
            Schema.enumString(
          enumValues: [
            'invoice',
            'receipt',
            'bill',
            'bank_statement',
            'payment_receipt',
            'other',
          ],
        ),
        'transactions':
            Schema.array(
          items:
              transactionSchema,
        ),
      },
    );

    final generationConfig =
        GenerationConfig(
      responseMimeType:
          'application/json',
      responseSchema:
          responseSchema,
      temperature: 0.1,
      maxOutputTokens: 4096,
    );

    return FirebaseAI
        .googleAI()
        .generativeModel(
      model: _modelName,
      generationConfig:
          generationConfig,
    );
  }

  // ============================================================
  // MAIN AI PROMPT
  // ============================================================

  TextPart _buildMainPrompt() {
    return const TextPart(
      '''
You are an expert financial document extraction engine.

Analyze the ENTIRE uploaded document.

The document may be:
- invoice
- receipt
- bill
- payment receipt
- tax invoice
- service invoice
- education invoice
- utility bill
- subscription invoice
- purchase receipt
- bank statement
- other financial document

Do NOT assume a fixed layout.

The layout can be completely different between documents.

Use the document's:
- visual layout
- tables
- labels
- text
- numbers
- relationships between values
- payment information

to understand what the transaction actually represents.

==================================================
MAIN TARGET
==================================================

Find the real transaction amount, date and category.

Return one transaction for a normal invoice/receipt.

Return multiple transactions for a bank statement when appropriate.

==================================================
TRANSACTION AMOUNT
==================================================

This is the most important field.

Do NOT simply choose the first number.

Do NOT simply choose the largest number.

Do NOT automatically choose:
- subtotal
- GST
- VAT
- tax
- discount
- service fee
- original course fee

Determine what money was actually paid, received, or is payable.

For a PAID invoice:
transaction_amount = actual amount paid.

For a PARTIALLY PAID invoice:
transaction_amount = actual amount paid.

For an UNPAID invoice:
transaction_amount = final amount payable.

For a receipt:
transaction_amount = final amount actually paid.

For a bank statement:
transaction_amount = actual transaction amount for each row.

Example:

Subtotal = 500
Tax = 90
Total = 590
Paid = 200
Balance = 390

Correct result:

transaction_amount = 200
subtotal = 500
tax = 90
total_amount = 590
paid_amount = 200
due_amount = 390
payment_status = partially_paid

==================================================
DATE
==================================================

Find the date that represents the transaction.

Possible formats include:

23JUL2026
23 Jul 2026
23 July 2026
23/07/2026
07/23/2026
2026-07-23
Jul 23, 2026

Return:

YYYY-MM-DD

==================================================
CATEGORY
==================================================

Choose a personal-finance category.

Examples:

salary -> Salary

refund -> Refund

course/training/AWS/CCNA/Python/
Linux/DevOps/education -> Education

shopping/Amazon/Flipkart/Myntra -> Shopping

restaurant/food/Swiggy/Zomato -> Food

Uber/Ola/Rapido/taxi -> Transport

electricity/internet/water -> Utilities

rent -> Rent

doctor/hospital/pharmacy -> Healthcare

insurance -> Insurance

software/SaaS/cloud subscription -> Software

hotel/flight/travel -> Travel

office supplies -> Office

business/professional service -> Professional Services

government payment -> Government

tax payment -> Taxes

bank fee/service charge -> Bank Charges

salary/refund/payment received -> suitable income category

==================================================
INCOME / EXPENSE
==================================================

is_income = true only when money is coming to the user.

Examples:

Salary received -> income
Refund received -> income
Interest received -> income
Customer payment received -> income

Normal invoice, bill, purchase or receipt -> expense

==================================================
DOCUMENT INFORMATION
==================================================

Extract when available:

vendor_name
invoice_number
currency
subtotal
tax
total_amount
paid_amount
due_amount
payment_status

Do not invent missing information.

Use:
"" for missing strings
0 for missing numbers
"unknown" for unknown payment status

==================================================
CONFIDENCE
==================================================

confidence must be between 0 and 1.

0.90 to 1.00:
very clear

0.75 to 0.89:
clear

0.50 to 0.74:
some uncertainty

below 0.50:
very uncertain

evidence should briefly explain why you selected:
- transaction amount
- date
- category

==================================================
IMPORTANT
==================================================

Do not reject a document simply because its layout is unusual.

Use semantic understanding.

The purpose is to understand the financial meaning of the whole document rather than searching for fixed labels.

Return ONLY the requested JSON.
''',
    );
  }

  // ============================================================
  // RETRY PROMPT
  // ============================================================

  TextPart _buildRetryPrompt() {
    return const TextPart(
      '''
Re-analyze this financial document from the beginning.

The previous extraction did not identify a valid transaction.

The document may use an unusual layout or unusual terminology.

Carefully inspect the complete document.

Look for:
- date
- invoice date
- receipt date
- payment date
- vendor
- company
- invoice number
- order number
- subtotal
- tax
- GST
- VAT
- discount
- service charge
- grand total
- total
- amount payable
- amount paid
- paid
- amount received
- balance
- due
- outstanding
- payment status

Determine the actual financial event.

For a paid invoice:
use the amount actually paid.

For a partially paid invoice:
use the amount actually paid.

For an unpaid invoice:
use the final amount payable.

For a receipt:
use the final amount charged/paid.

For a bank statement:
return each actual transaction separately.

Do not use GST, VAT, tax, subtotal or a random number as the transaction amount.

Find the real date.

Determine whether this is income or expense.

Determine the most useful personal-finance category.

Do not invent information.

Even if the invoice looks completely different from common invoices, attempt to understand it semantically.

Return ONLY the requested JSON.
''',
    );
  }

  // ============================================================
  // PARSE AI RESPONSE
  // ============================================================

  List<AiExtractedTransaction> _parseResponse(
    String? responseText,
  ) {
    if (responseText == null ||
        responseText.trim().isEmpty) {
      return [];
    }

    String cleaned =
        responseText.trim();

    // Remove markdown fences if model returned them.
    if (cleaned.startsWith('```')) {
      cleaned = cleaned.replaceFirst(
        RegExp(
          r'^```(?:json)?',
          caseSensitive: false,
        ),
        '',
      );

      if (cleaned.endsWith('```')) {
        cleaned =
            cleaned.substring(
          0,
          cleaned.length - 3,
        );
      }

      cleaned = cleaned.trim();
    }

    dynamic decoded;

    try {
      decoded =
          jsonDecode(cleaned);
    } catch (_) {
      final start =
          cleaned.indexOf('{');

      final end =
          cleaned.lastIndexOf('}');

      if (start == -1 ||
          end == -1 ||
          end <= start) {
        return [];
      }

      try {
        final jsonOnly =
            cleaned.substring(
          start,
          end + 1,
        );

        decoded =
            jsonDecode(jsonOnly);
      } catch (_) {
        return [];
      }
    }

    if (decoded
        is! Map<String, dynamic>) {
      return [];
    }

    final rawTransactions =
        decoded['transactions'];

    if (rawTransactions
        is! List) {
      return [];
    }

    final documentType =
        _stringValue(
      decoded['document_type'],
      'other',
    );

    final result =
        <AiExtractedTransaction>[];

    for (final rawTransaction
        in rawTransactions) {
      if (rawTransaction
          is! Map) {
        continue;
      }

      final json =
          Map<String, dynamic>.from(
        rawTransaction,
      );

      // Make sure the document type exists
      // even if the individual transaction
      // does not contain it.
      json['document_type'] =
          _stringValue(
        json['document_type'],
        documentType,
      );

      final transaction =
          AiExtractedTransaction
              .fromJson(
        json,
      );

      if (_isValidTransaction(
        transaction,
      )) {
        result.add(
          transaction,
        );
      }
    }

    return _removeDuplicates(
      result,
    );
  }

  // ============================================================
  // VALIDATE TRANSACTION
  // ============================================================

  bool _isValidTransaction(
    AiExtractedTransaction transaction,
  ) {
    if (transaction.transactionAmount <=
        0) {
      return false;
    }

    if (transaction.confidence < 0 ||
        transaction.confidence > 1) {
      return false;
    }

    final year =
        transaction.date.year;

    if (year < 2000 ||
        year > 2100) {
      return false;
    }

    return true;
  }

  // ============================================================
  // REMOVE DUPLICATES
  // ============================================================

  List<AiExtractedTransaction>
      _removeDuplicates(
    List<AiExtractedTransaction>
        transactions,
  ) {
    final result =
        <AiExtractedTransaction>[];

    final seen =
        <String>{};

    for (final transaction
        in transactions) {
      final key =
          '${transaction.date.year}-'
          '${transaction.date.month}-'
          '${transaction.date.day}|'
          '${transaction.transactionAmount.toStringAsFixed(2)}|'
          '${transaction.title.toLowerCase().trim()}|'
          '${transaction.isIncome}';

      if (seen.add(key)) {
        result.add(
          transaction,
        );
      }
    }

    return result;
  }

  // ============================================================
  // MIME TYPE
  // ============================================================

  String _getMimeType(
    String extension,
  ) {
    switch (extension
        .toLowerCase()
        .replaceAll('.', '')) {
      case 'pdf':
        return 'application/pdf';

      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';

      case 'png':
        return 'image/png';

      case 'webp':
        return 'image/webp';

      default:
        throw Exception(
          'Unsupported document type: .$extension',
        );
    }
  }

  // ============================================================
  // STRING
  // ============================================================

  String _stringValue(
    dynamic value,
    String fallback,
  ) {
    if (value == null) {
      return fallback;
    }

    final text =
        value.toString().trim();

    if (text.isEmpty) {
      return fallback;
    }

    return text;
  }
}

