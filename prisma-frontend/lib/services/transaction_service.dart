import '../models/transaction.dart';
import '../models/financial_summary.dart';
import '../models/spending_feedback.dart';

class TransactionService {
  static const double frictionThreshold = 20.0;

  /// Returns a list of recent transactions.
  Future<List<Transaction>> getRecentTransactions() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _mockTransactions;
  }

  /// Returns the financial summary including debt, earnings, and goals.
  Future<FinancialSummary> getFinancialSummary() async {
    await Future.delayed(const Duration(milliseconds: 800));
    return _mockSummary;
  }

  ReflectionPrompt buildReflectionPrompt({
    required String merchant,
    required double amount,
    required TransactionCategory category,
    FinancialSummary? summary,
  }) {
    final profile = summary ?? _mockSummary;
    final goalName = _goalName(profile.goalDescription);
    final delayWeeks = _estimateGoalDelayWeeks(amount, profile);
    final projectedProgress = _estimateGoalProgressAfterSpend(amount, profile);

    return ReflectionPrompt(
      merchant: merchant,
      amount: amount,
      category: category,
      goalName: goalName,
      delayWeeks: delayWeeks,
      message:
          'This ${category.name} spend could push your "$goalName" plan back by about $delayWeeks week${delayWeeks == 1 ? '' : 's'}.',
      supportingMessage:
          'If you continue, your goal progress may slip to ${projectedProgress.toStringAsFixed(0)}%.',
    );
  }

  EmotionalFeedback buildPostPaymentFeedback({
    required Transaction transaction,
    FinancialSummary? summary,
    List<Transaction>? existingTransactions,
    int currentStreak = 0,
  }) {
    final profile = summary ?? _mockSummary;
    final baselineTransactions = existingTransactions ?? _mockTransactions;
    final monthlyTotal =
        _calculateMonthlyExpenses([...baselineTransactions, transaction]);
    final monthlyBudget = profile.monthlyBudget;
    final usageRatio =
        monthlyBudget == 0 ? 0.0 : (monthlyTotal / monthlyBudget);
    final lifestyleCount = _countLifestyleSpendsToday([
      ...baselineTransactions,
      transaction,
    ]);

    if (usageRatio >= 1 || transaction.amount >= monthlyBudget * 0.18) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.overspending,
        tone: EmotionalFeedbackTone.cold,
        title: 'That one stings',
        message:
            'RM${transaction.amount.toStringAsFixed(0)} just went to ${transaction.title}. You are now at ${(usageRatio * 100).toStringAsFixed(0)}% of this month\'s budget.',
        streakCount: 0,
      );
    }

    if (_isLifestyleCategory(transaction.category) && lifestyleCount >= 3) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.mindful,
        tone: EmotionalFeedbackTone.neutral,
        title: 'Pattern spotted',
        message:
            'This is lifestyle spend number $lifestyleCount today. A small pause now can protect your budget for the rest of the week.',
        streakCount: currentStreak,
      );
    }

    return EmotionalFeedback(
      kind: SpendingFeedbackKind.achievement,
      tone: EmotionalFeedbackTone.warm,
      title: 'Still in control',
      message:
          'You handled the purchase and still have RM${(monthlyBudget - monthlyTotal).toStringAsFixed(0)} left in this month\'s plan.',
      streakCount: currentStreak + 1,
      showConfetti: usageRatio <= 0.7,
    );
  }

  /// Generates a praise message when the user achieves a financial goal.
  String generateGoalPraise(double progress) {
    if (progress >= 100) {
      return '🏆 AMAZING! You\'ve reached your financial goal! '
          'Your discipline and hard work are truly paying off. '
          'Time to set a new goal!';
    }
    if (progress >= 75) {
      return '🌟 Almost there! You\'re ${progress.toStringAsFixed(0)}% to your goal. '
          'Just a little more push and you\'ll make it!';
    }
    if (progress >= 50) {
      return '💪 Great progress! You\'re halfway to your goal '
          '(${progress.toStringAsFixed(0)}% complete). Keep going!';
    }
    if (progress >= 25) {
      return '👍 Nice start! You\'re ${progress.toStringAsFixed(0)}% of the way. '
          'Every step counts — stay consistent!';
    }
    return '🚀 You\'re on your way! ${progress.toStringAsFixed(0)}% towards your goal. '
        'Small steps lead to big achievements!';
  }

  double _calculateMonthlyExpenses([List<Transaction>? transactions]) {
    final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
    return (transactions ?? _mockTransactions)
        .where((t) => t.isExpense && t.date.isAfter(oneMonthAgo))
        .fold(0, (sum, t) => sum + t.amount);
  }

  int _estimateGoalDelayWeeks(double amount, FinancialSummary summary) {
    final weeklyContribution = (summary.budgetRemaining / 8).clamp(15.0, 120.0);
    return (amount / weeklyContribution).ceil().clamp(1, 12);
  }

  int _countLifestyleSpendsToday(List<Transaction> transactions) {
    final now = DateTime.now();
    return transactions.where((transaction) {
      return transaction.isExpense &&
          _isLifestyleCategory(transaction.category) &&
          transaction.date.year == now.year &&
          transaction.date.month == now.month &&
          transaction.date.day == now.day;
    }).length;
  }

  bool _isLifestyleCategory(TransactionCategory category) {
    return switch (category) {
      TransactionCategory.food ||
      TransactionCategory.entertainment ||
      TransactionCategory.shopping => true,
      _ => false,
    };
  }

  double _estimateGoalProgressAfterSpend(
    double amount,
    FinancialSummary summary,
  ) {
    final goalAmount = _extractGoalAmount(summary.goalDescription);
    if (goalAmount == null || goalAmount <= 0) {
      return summary.goalProgress;
    }

    final currentSaved = goalAmount * (summary.goalProgress / 100);
    final projectedSavings = (currentSaved - amount).clamp(0, goalAmount);
    return (projectedSavings / goalAmount) * 100;
  }

  double? _extractGoalAmount(String description) {
    final match = RegExp(r'(\d[\d,]*(?:\.\d+)?)').firstMatch(description);
    if (match == null) {
      return null;
    }

    return double.tryParse(match.group(1)!.replaceAll(',', ''));
  }

  String _goalName(String description) {
    final match = RegExp(
      r'for\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(description);
    if (match != null && match.group(1) != null) {
      return match.group(1)!.trim();
    }
    return description.trim();
  }

  /// Simulates processing a payment and returning a transaction.
  Future<Transaction> processPayment({
    required String merchant,
    required double amount,
    required TransactionCategory category,
  }) async {
    await Future.delayed(const Duration(seconds: 1));
    return Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: merchant,
      amount: amount,
      type: TransactionType.expense,
      category: category,
      date: DateTime.now(),
      description: 'Payment at $merchant',
    );
  }
}

final List<Transaction> _mockTransactions = [
  Transaction(
    id: 'txn_001',
    title: 'Starbucks Coffee',
    amount: 5.75,
    type: TransactionType.expense,
    category: TransactionCategory.food,
    date: DateTime.now().subtract(const Duration(hours: 2)),
  ),
  Transaction(
    id: 'txn_002',
    title: 'Uber Ride',
    amount: 18.50,
    type: TransactionType.expense,
    category: TransactionCategory.transport,
    date: DateTime.now().subtract(const Duration(days: 1)),
  ),
  Transaction(
    id: 'txn_003',
    title: 'Monthly Salary',
    amount: 5000,
    type: TransactionType.income,
    category: TransactionCategory.salary,
    date: DateTime.now().subtract(const Duration(days: 2)),
  ),
  Transaction(
    id: 'txn_004',
    title: 'Amazon Shopping',
    amount: 89.99,
    type: TransactionType.expense,
    category: TransactionCategory.shopping,
    date: DateTime.now().subtract(const Duration(days: 3)),
  ),
  Transaction(
    id: 'txn_005',
    title: 'Electric Bill',
    amount: 120.00,
    type: TransactionType.expense,
    category: TransactionCategory.utilities,
    date: DateTime.now().subtract(const Duration(days: 5)),
  ),
  Transaction(
    id: 'txn_006',
    title: 'Netflix Subscription',
    amount: 15.99,
    type: TransactionType.expense,
    category: TransactionCategory.entertainment,
    date: DateTime.now().subtract(const Duration(days: 7)),
  ),
  Transaction(
    id: 'txn_007',
    title: 'Freelance Project',
    amount: 800.00,
    type: TransactionType.income,
    category: TransactionCategory.other,
    date: DateTime.now().subtract(const Duration(days: 10)),
    description: 'Web development gig',
  ),
  Transaction(
    id: 'txn_008',
    title: 'Gym Membership',
    amount: 49.99,
    type: TransactionType.expense,
    category: TransactionCategory.healthcare,
    date: DateTime.now().subtract(const Duration(days: 14)),
  ),
];

final FinancialSummary _mockSummary = FinancialSummary(
  totalEarnings: 5800.00,
  totalExpenses: 300.23,
  totalDebt: 2500.00,
  savings: 3500.00,
  monthlyBudget: 2000.00,
  monthlySpending: 1450.00,
  goalProgress: 67.0,
  goalDescription: 'Save \$5,000 for emergency fund',
  recentTransactions: _mockTransactions.take(5).toList(),
);
