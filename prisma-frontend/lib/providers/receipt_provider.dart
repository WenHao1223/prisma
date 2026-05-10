import 'package:flutter/foundation.dart';
import '../models/receipt.dart';
import '../services/receipt_service.dart';

class ReceiptProvider extends ChangeNotifier {
  final ReceiptService _receiptService = ReceiptService();

  List<Receipt> _receipts = [];
  List<Receipt> _filteredReceipts = [];
  Receipt? _selectedReceipt;
  bool _isLoading = false;
  String _error = '';
  String _searchQuery = '';
  ReceiptStatus? _statusFilter;
  String? _categoryFilter;
  DateTime? _startDateFilter;
  DateTime? _endDateFilter;

  // Getters
  List<Receipt> get receipts => List.unmodifiable(_receipts);
  List<Receipt> get filteredReceipts => List.unmodifiable(_filteredReceipts);
  Receipt? get selectedReceipt => _selectedReceipt;
  bool get isLoading => _isLoading;
  String get error => _error;
  String get searchQuery => _searchQuery;
  ReceiptStatus? get statusFilter => _statusFilter;
  String? get categoryFilter => _categoryFilter;

  // Statistics
  double get totalSpent =>
      _filteredReceipts.fold(0.0, (sum, r) => sum + r.amount);
  int get totalReceipts => _filteredReceipts.length;
  int get pendingReceipts =>
      _filteredReceipts.where((r) => r.isPending).length;
  int get completedReceipts =>
      _filteredReceipts.where((r) => r.isCompleted).length;
  int get failedReceipts =>
      _filteredReceipts.where((r) => r.isFailed).length;

  // Load all receipts
  Future<void> loadReceipts() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _receipts = await _receiptService.getReceiptHistory();
      _applyFilters();
    } catch (e) {
      _error = 'Failed to load receipts: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Search receipts
  Future<void> searchReceipts(String query) async {
    _searchQuery = query;
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      if (query.isEmpty) {
        _filteredReceipts = _receipts;
      } else {
        _filteredReceipts = await _receiptService.searchReceipts(query);
      }
    } catch (e) {
      _error = 'Search failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Filter by status
  Future<void> filterByStatus(ReceiptStatus? status) async {
    _statusFilter = status;
    await _applyFilters();
  }

  // Filter by category
  Future<void> filterByCategory(String? category) async {
    _categoryFilter = category;
    await _applyFilters();
  }

  // Filter by date range
  Future<void> filterByDateRange(DateTime? startDate, DateTime? endDate) async {
    _startDateFilter = startDate;
    _endDateFilter = endDate;
    await _applyFilters();
  }

  // Apply all active filters
  Future<void> _applyFilters() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _filteredReceipts = await _receiptService.getReceipts(
        status: _statusFilter,
        category: _categoryFilter,
        startDate: _startDateFilter,
        endDate: _endDateFilter,
      );

      // Apply search query if active
      if (_searchQuery.isNotEmpty) {
        final searchResults =
            await _receiptService.searchReceipts(_searchQuery);
        // Intersect with filtered results
        final filterIds = _filteredReceipts.map((r) => r.id).toSet();
        _filteredReceipts = searchResults
            .where((r) => filterIds.contains(r.id))
            .toList();
      }

      // Sort by date (newest first)
      _filteredReceipts.sort((a, b) => b.dateTime.compareTo(a.dateTime));
    } catch (e) {
      _error = 'Failed to apply filters: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Clear all filters
  Future<void> clearFilters() async {
    _searchQuery = '';
    _statusFilter = null;
    _categoryFilter = null;
    _startDateFilter = null;
    _endDateFilter = null;
    _filteredReceipts = _receipts;
    notifyListeners();
  }

  // Get receipt details
  Future<void> getReceiptDetails(String id) async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _selectedReceipt = await _receiptService.getReceiptById(id);
      if (_selectedReceipt == null) {
        _error = 'Receipt not found';
      }
    } catch (e) {
      _error = 'Failed to load receipt details: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Download receipt as PDF
  Future<String?> downloadReceiptPdf(String receiptId) async {
    try {
      return await _receiptService.downloadReceiptPdf(receiptId);
    } catch (e) {
      _error = 'Failed to download receipt: $e';
      notifyListeners();
      return null;
    }
  }

  // Share receipt
  Future<String?> shareReceipt(String receiptId) async {
    try {
      return await _receiptService.shareReceipt(receiptId);
    } catch (e) {
      _error = 'Failed to share receipt: $e';
      notifyListeners();
      return null;
    }
  }

  // Create new receipt
  Future<Receipt?> createReceipt({
    required String transactionId,
    required double amount,
    required String description,
    required String category,
    required PaymentMethod paymentMethod,
    String? userAccountDetails,
    String? notes,
  }) async {
    try {
      final receipt = await _receiptService.createReceipt(
        transactionId: transactionId,
        amount: amount,
        description: description,
        category: category,
        paymentMethod: paymentMethod,
        userAccountDetails: userAccountDetails,
        notes: notes,
      );

      _receipts.add(receipt);
      _applyFilters();
      return receipt;
    } catch (e) {
      _error = 'Failed to create receipt: $e';
      notifyListeners();
      return null;
    }
  }

  // Get unique categories from all receipts
  List<String> getCategories() {
    final categories = <String>{};
    for (final receipt in _receipts) {
      categories.add(receipt.category);
    }
    return categories.toList()..sort();
  }

  // Get receipt summary by category
  Map<String, double> getCategoryTotals() {
    final totals = <String, double>{};
    for (final receipt in _filteredReceipts) {
      totals[receipt.category] =
          (totals[receipt.category] ?? 0) + receipt.amount;
    }
    return totals;
  }
}
