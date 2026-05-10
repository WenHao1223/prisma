import '../models/receipt.dart';
import 'package:uuid/uuid.dart';

class ReceiptService {
  /// Fetch all receipts from backend API
  Future<List<Receipt>> getReceiptHistory() async {
    try {
      // TODO: Replace with actual API call
      // final response = await http.get(Uri.parse('$_baseUrl/history'));
      // if (response.statusCode == 200) {
      //   final List<dynamic> jsonData = jsonDecode(response.body);
      //   return jsonData.map((data) => Receipt.fromMap(data)).toList();
      // }

      // Mock implementation for now
      await Future.delayed(const Duration(milliseconds: 800));
      return _mockReceipts;
    } catch (e) {
      throw Exception('Failed to load receipts: $e');
    }
  }

  /// Fetch receipts with filters
  Future<List<Receipt>> getReceipts({
    ReceiptStatus? status,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      // TODO: Replace with actual API call with query parameters
      // final queryParams = {
      //   if (status != null) 'status': status.name,
      //   if (category != null) 'category': category,
      //   if (startDate != null) 'startDate': startDate.toIso8601String(),
      //   if (endDate != null) 'endDate': endDate.toIso8601String(),
      // };
      // final response = await http.get(
      //   Uri.parse('$_baseUrl/filter').replace(queryParameters: queryParams),
      // );

      await Future.delayed(const Duration(milliseconds: 600));

      List<Receipt> filtered = _mockReceipts;

      if (status != null) {
        filtered = filtered.where((r) => r.status == status).toList();
      }
      if (category != null) {
        filtered = filtered.where((r) => r.category == category).toList();
      }
      if (startDate != null) {
        filtered = filtered.where((r) => r.dateTime.isAfter(startDate)).toList();
      }
      if (endDate != null) {
        filtered = filtered.where((r) => r.dateTime.isBefore(endDate)).toList();
      }

      return filtered;
    } catch (e) {
      throw Exception('Failed to filter receipts: $e');
    }
  }

  /// Search receipts by description or category
  Future<List<Receipt>> searchReceipts(String query) async {
    try {
      // TODO: Replace with actual API call
      // final response = await http.get(
      //   Uri.parse('$_baseUrl/search').replace(queryParameters: {'q': query}),
      // );

      await Future.delayed(const Duration(milliseconds: 500));

      final lowerQuery = query.toLowerCase();
      return _mockReceipts
          .where((r) =>
              r.description.toLowerCase().contains(lowerQuery) ||
              r.category.toLowerCase().contains(lowerQuery) ||
              r.transactionId.toLowerCase().contains(lowerQuery))
          .toList();
    } catch (e) {
      throw Exception('Failed to search receipts: $e');
    }
  }

  /// Get a single receipt by ID
  Future<Receipt?> getReceiptById(String id) async {
    try {
      // TODO: Replace with actual API call
      // final response = await http.get(Uri.parse('$_baseUrl/$id'));

      await Future.delayed(const Duration(milliseconds: 400));

      return _mockReceipts.firstWhere((r) => r.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Download/Export receipt as PDF (returns file path or URL)
  Future<String> downloadReceiptPdf(String receiptId) async {
    try {
      // TODO: Replace with actual API call to generate PDF
      // final response = await http.get(
      //   Uri.parse('$_baseUrl/$receiptId/pdf'),
      // );

      await Future.delayed(const Duration(milliseconds: 1000));
      // In real implementation, save file and return path
      return '/storage/emulated/0/Downloads/receipt_$receiptId.pdf';
    } catch (e) {
      throw Exception('Failed to download receipt PDF: $e');
    }
  }

  /// Share receipt (returns shareable URL or data)
  Future<String> shareReceipt(String receiptId) async {
    try {
      // TODO: Replace with actual API call to generate share link
      // final response = await http.post(
      //   Uri.parse('$_baseUrl/$receiptId/share'),
      // );

      await Future.delayed(const Duration(milliseconds: 500));
      return 'https://share.example.com/receipt/$receiptId';
    } catch (e) {
      throw Exception('Failed to share receipt: $e');
    }
  }

  /// Create a new receipt
  Future<Receipt> createReceipt({
    required String transactionId,
    required double amount,
    required String description,
    required String category,
    required PaymentMethod paymentMethod,
    String? userAccountDetails,
    String? notes,
  }) async {
    try {
      // TODO: Replace with actual API call
      // final response = await http.post(
      //   Uri.parse(_baseUrl),
      //   headers: {'Content-Type': 'application/json'},
      //   body: jsonEncode({
      //     'transactionId': transactionId,
      //     'amount': amount,
      //     'description': description,
      //     'category': category,
      //     'paymentMethod': paymentMethod.name,
      //     'userAccountDetails': userAccountDetails,
      //     'notes': notes,
      //   }),
      // );

      await Future.delayed(const Duration(milliseconds: 600));

      final receipt = Receipt(
        id: const Uuid().v4(),
        transactionId: transactionId,
        amount: amount,
        currency: 'RM',
        dateTime: DateTime.now(),
        description: description,
        category: category,
        status: ReceiptStatus.completed,
        userAccountDetails: userAccountDetails,
        paymentMethod: paymentMethod,
        notes: notes,
      );

      return receipt;
    } catch (e) {
      throw Exception('Failed to create receipt: $e');
    }
  }

  // Mock data for development
  static final List<Receipt> _mockReceipts = [
    Receipt(
      id: '1',
      transactionId: 'TXN001',
      amount: 45.50,
      currency: 'RM',
      dateTime: DateTime.now().subtract(const Duration(days: 1)),
      description: 'Grocery Store Purchase',
      category: 'Food',
      status: ReceiptStatus.completed,
      serviceProvider: 'GX Bank',
      userAccountDetails: 'John Doe - Account 1234',
      paymentMethod: PaymentMethod.creditCard,
      notes: 'Weekly groceries',
    ),
    Receipt(
      id: '2',
      transactionId: 'TXN002',
      amount: 12.99,
      currency: 'RM',
      dateTime: DateTime.now().subtract(const Duration(days: 2)),
      description: 'Coffee Shop',
      category: 'Food',
      status: ReceiptStatus.completed,
      serviceProvider: 'GX Bank',
      userAccountDetails: 'John Doe - Account 1234',
      paymentMethod: PaymentMethod.debitCard,
    ),
    Receipt(
      id: '3',
      transactionId: 'TXN003',
      amount: 89.99,
      currency: 'RM',
      dateTime: DateTime.now().subtract(const Duration(days: 3)),
      description: 'Online Purchase - Electronics',
      category: 'Shopping',
      status: ReceiptStatus.completed,
      serviceProvider: 'GX Bank',
      userAccountDetails: 'John Doe - Account 1234',
      paymentMethod: PaymentMethod.creditCard,
      notes: 'USB Cable and adapters',
    ),
    Receipt(
      id: '4',
      transactionId: 'TXN004',
      amount: 156.00,
      currency: 'RM',
      dateTime: DateTime.now().subtract(const Duration(days: 5)),
      description: 'Medical Clinic Visit',
      category: 'Healthcare',
      status: ReceiptStatus.completed,
      serviceProvider: 'GX Bank',
      userAccountDetails: 'John Doe - Account 1234',
      paymentMethod: PaymentMethod.bank,
    ),
    Receipt(
      id: '5',
      transactionId: 'TXN005',
      amount: 45.00,
      currency: 'RM',
      dateTime: DateTime.now().subtract(const Duration(days: 6)),
      description: 'Transport - Uber',
      category: 'Transport',
      status: ReceiptStatus.pending,
      serviceProvider: 'GX Bank',
      userAccountDetails: 'John Doe - Account 1234',
      paymentMethod: PaymentMethod.wallet,
    ),
    Receipt(
      id: '6',
      transactionId: 'TXN006',
      amount: 250.00,
      currency: 'RM',
      dateTime: DateTime.now().subtract(const Duration(days: 7)),
      description: 'Utility Bill Payment',
      category: 'Utilities',
      status: ReceiptStatus.failed,
      serviceProvider: 'GX Bank',
      userAccountDetails: 'John Doe - Account 1234',
      paymentMethod: PaymentMethod.bank,
      notes: 'Failed payment - retry needed',
    ),
  ];
}
