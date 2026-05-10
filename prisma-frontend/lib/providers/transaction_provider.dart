import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../models/financial_summary.dart';
import '../models/spending_feedback.dart';
import '../services/transaction_service.dart';
import '../services/user_service.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionService _transactionService = TransactionService();
  final UserService _userService = UserService();

  List<Transaction> _transactions = [];
  FinancialSummary? _summary;
  bool _isLoading = false;
  String? _notificationMessage;
  String _error = '';

  // Pre/Post payment state
  bool _isProcessingPayment = false;
  bool _isCompletingPayment = false;
  ReflectionPrompt? _reflectionPrompt;
  EmotionalFeedback? _emotionalFeedback;
  String? _goalPraiseMessage;
  int _budgetStreak = 0;
  _PendingPayment? _pendingPayment;

  List<Transaction> get transactions => List.unmodifiable(_transactions);
  FinancialSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get notificationMessage => _notificationMessage;
  String? get prePaymentNotification => _reflectionPrompt?.message;
  String? get postPaymentNotification => _emotionalFeedback?.message;
  String? get goalPraiseMessage => _goalPraiseMessage;
  bool get isProcessingPayment => _isProcessingPayment;
  bool get isCompletingPayment => _isCompletingPayment;
  String get error => _error;
  ReflectionPrompt? get reflectionPrompt => _reflectionPrompt;
  EmotionalFeedback? get emotionalFeedback => _emotionalFeedback;
  int get budgetStreak => _budgetStreak;

  /// Load transactions and financial summary.
  Future<void> loadData() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      _transactions = await _transactionService.getRecentTransactions();
      _summary = await _transactionService.getFinancialSummary();
      _checkGoalProgress();
    } catch (e) {
      _error = 'Failed to load financial data.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Simulate starting a payment (generates a pre-payment friction notification).
  Future<void> initiatePayment({
    required String merchant,
    required double amount,
    required TransactionCategory category,
  }) async {
    _isProcessingPayment = true;
    _pendingPayment = _PendingPayment(
      merchant: merchant,
      amount: amount,
      category: category,
    );
    _notificationMessage = null;
    _emotionalFeedback = null;

    final profile = await _userService.getProfile();
    final shouldIntervene =
        profile.frictionEnabled &&
        amount >= TransactionService.frictionThreshold;

    if (shouldIntervene) {
      _reflectionPrompt = _transactionService.buildReflectionPrompt(
        merchant: merchant,
        amount: amount,
        category: category,
        summary: _summary,
      );
      notifyListeners();
      return;
    }

    _reflectionPrompt = null;
    notifyListeners();
    await confirmPayment();
  }

  /// Confirm and complete the payment (generates post-payment guilt/praise).
  Future<void> confirmPayment() async {
    final pendingPayment = _pendingPayment;
    if (!_isProcessingPayment || pendingPayment == null) return;

    _reflectionPrompt = null;
    notifyListeners();

    try {
      _isCompletingPayment = true;
      notifyListeners();

      final transaction = await _transactionService.processPayment(
        merchant: pendingPayment.merchant,
        amount: pendingPayment.amount,
        category: pendingPayment.category,
      );
      _transactions.insert(0, transaction);
      _summary = _buildUpdatedSummary(transaction);

      final profile = await _userService.getProfile();
      if (profile.guiltEnabled) {
        _emotionalFeedback = _transactionService.buildPostPaymentFeedback(
          transaction: transaction,
          summary: _summary,
          existingTransactions: _transactions.skip(1).toList(),
          currentStreak: _budgetStreak,
        );
        _budgetStreak = _emotionalFeedback!.streakCount;
      }
      _checkGoalProgress();
    } catch (e) {
      _error = 'Payment failed. Please try again.';
    } finally {
      _isCompletingPayment = false;
      _isProcessingPayment = false;
      _pendingPayment = null;
    }

    notifyListeners();
  }

  /// Cancel the pending payment.
  void cancelPayment() {
    _isProcessingPayment = false;
    _pendingPayment = null;
    _reflectionPrompt = null;
    _emotionalFeedback = EmotionalFeedback(
      kind: SpendingFeedbackKind.achievement,
      tone: EmotionalFeedbackTone.warm,
      title: 'Impulse Avoided',
      message:
          'You walked away from a non-essential spend. That protects your goal and keeps your habit streak alive.',
      streakCount: _budgetStreak + 1,
      showConfetti: true,
    );
    _budgetStreak = _emotionalFeedback!.streakCount;
    _notificationMessage = 'Payment cancelled. Good call for future-you.';
    notifyListeners();
  }

  /// Dismiss notification messages.
  void dismissNotification() {
    _notificationMessage = null;
    _reflectionPrompt = null;
    _emotionalFeedback = null;
    _goalPraiseMessage = null;
    notifyListeners();
  }

  /// Check and update goal progress praise.
  void _checkGoalProgress() {
    if (_summary != null) {
      _goalPraiseMessage = _transactionService.generateGoalPraise(
        _summary!.goalProgress,
      );
    }
  }

  /// Refresh data from the service.
  Future<void> refresh() async {
    await loadData();
  }

  FinancialSummary? _buildUpdatedSummary(Transaction transaction) {
    final current = _summary;
    if (current == null || !transaction.isExpense) {
      return current;
    }

    final updatedTransactions = [
      transaction,
      ...current.recentTransactions,
    ].take(5).toList();
    final updatedSpending = current.monthlySpending + transaction.amount;
    final updatedExpenses = current.totalExpenses + transaction.amount;
    final goalAmount = _extractGoalAmount(current.goalDescription);
    final projectedGoalProgress = goalAmount == null || goalAmount <= 0
        ? current.goalProgress
        : ((((goalAmount * (current.goalProgress / 100)) - transaction.amount)
                          .clamp(0, goalAmount) /
                      goalAmount) *
                  100)
              .toDouble();
    final updatedSavings = current.savings - transaction.amount;

    return FinancialSummary(
      totalEarnings: current.totalEarnings,
      totalExpenses: updatedExpenses,
      totalDebt: current.totalDebt,
      savings: updatedSavings > 0 ? updatedSavings : 0,
      monthlyBudget: current.monthlyBudget,
      monthlySpending: updatedSpending,
      goalProgress: projectedGoalProgress,
      goalDescription: current.goalDescription,
      recentTransactions: updatedTransactions,
    );
  }

  double? _extractGoalAmount(String description) {
    final match = RegExp(r'(\d[\d,]*(?:\.\d+)?)').firstMatch(description);
    if (match == null) {
      return null;
    }
    return double.tryParse(match.group(1)!.replaceAll(',', ''));
  }
}

class _PendingPayment {
  final String merchant;
  final double amount;
  final TransactionCategory category;

  const _PendingPayment({
    required this.merchant,
    required this.amount,
    required this.category,
  });
}
