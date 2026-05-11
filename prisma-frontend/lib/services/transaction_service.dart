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

    // Create more impactful messaging based on severity
    final message = _buildReflectionMessage(
      amount,
      goalName,
      delayWeeks,
      profile,
    );

    final supportingMessage = _buildSupportingMessage(
      amount,
      delayWeeks,
      projectedProgress,
      profile,
      category,
    );

    return ReflectionPrompt(
      merchant: merchant,
      amount: amount,
      category: category,
      goalName: goalName,
      delayWeeks: delayWeeks,
      message: message,
      supportingMessage: supportingMessage,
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
    final remaining = monthlyBudget - monthlyTotal;
    final lifestyleCount = _countLifestyleSpendsToday([
      ...baselineTransactions,
      transaction,
    ]);

    // OVERSPENDING: Cold/serious tone with guilt messaging
    if (usageRatio >= 1) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.overspending,
        tone: EmotionalFeedbackTone.cold,
        title: '⚠️ Over Budget',
        message:
            'You\'ve exceeded your monthly budget by RM${remaining.abs().toStringAsFixed(0)}. Your future self is getting nervous. It\'s time to pump the brakes.',
        streakCount: 0,
      );
    }

    // HIGH-VALUE SPEND: Serious/warning tone
    if (transaction.amount >= monthlyBudget * 0.18) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.overspending,
        tone: EmotionalFeedbackTone.cold,
        title: '💸 That\'s a big one',
        message:
            'RM${transaction.amount.toStringAsFixed(0)} to ${transaction.title}. That\'s ${((transaction.amount / monthlyBudget) * 100).toStringAsFixed(0)}% of your monthly budget in one go. Proceed with caution.',
        streakCount: 0,
      );
    }

    // LIFESTYLE PATTERN: Multiple non-essential spends detected
    if (_isLifestyleCategory(transaction.category) && lifestyleCount >= 3) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.mindful,
        tone: EmotionalFeedbackTone.neutral,
        title: '🔔 Pattern Alert',
        message:
            'That\'s the ${_ordinalNumber(lifestyleCount)} lifestyle spend today. Your future self is getting nervous. A small pause now protects your budget for the week.',
        streakCount: currentStreak,
      );
    }

    // NEAR-LIMIT WARNING: Getting close to budget threshold
    if (usageRatio >= 0.85) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.mindful,
        tone: EmotionalFeedbackTone.neutral,
        title: '📊 Getting Close',
        message:
            'You\'re at ${(usageRatio * 100).toStringAsFixed(0)}% of your budget. Only RM${remaining.toStringAsFixed(0)} left to spend safely this month.',
        streakCount: currentStreak,
      );
    }

    // HEALTHY SPENDING: Good budget discipline
    if (usageRatio <= 0.7) {
      return EmotionalFeedback(
        kind: SpendingFeedbackKind.achievement,
        tone: EmotionalFeedbackTone.warm,
        title: '✨ Streak Alive!',
        message:
            'You\'re staying disciplined! RM${remaining.toStringAsFixed(0)} still available. Your ${currentStreak + 1}x streak is growing. Keep it up!',
        streakCount: currentStreak + 1,
        showConfetti: true,
      );
    }

    // MODERATE SPENDING: Still in control
    return EmotionalFeedback(
      kind: SpendingFeedbackKind.achievement,
      tone: EmotionalFeedbackTone.warm,
      title: '💪 Still Good',
      message:
          'You\'re managing well. RM${remaining.toStringAsFixed(0)} left in your budget. Your ${currentStreak + 1}x streak continues.',
      streakCount: currentStreak + 1,
      showConfetti: false,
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

  String _ordinalNumber(int n) {
    if (n % 100 >= 11 && n % 100 <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }

  String _buildReflectionMessage(
    double amount,
    String goalName,
    int delayWeeks,
    FinancialSummary summary,
  ) {
    if (delayWeeks >= 8) {
      return 'Hold up. This RM${amount.toStringAsFixed(0)} purchase delays your "$goalName" goal by $delayWeeks weeks.';
    } else if (delayWeeks >= 4) {
      return 'This spend pushes your "$goalName" goal back by $delayWeeks weeks.';
    } else {
      return 'This purchase delays your "$goalName" by ${delayWeeks} week${delayWeeks > 1 ? 's' : ''}.';
    }
  }

  String _buildSupportingMessage(
    double amount,
    int delayWeeks,
    double projectedProgress,
    FinancialSummary summary,
    TransactionCategory category,
  ) {
    final remaining = summary.monthlyBudget - (summary.monthlySpending + amount);
    final categoryName = category.name;

    if (delayWeeks >= 8) {
      return 'A lot of $categoryName spends add up. After this, you\'ll be at ${projectedProgress.toStringAsFixed(0)}% of your goal. Is this worth the delay?';
    } else if (remaining < amount * 2) {
      return 'You\'ll only have RM${remaining.toStringAsFixed(0)} left. One or two more purchases and you\'re over budget.';
    } else {
      return 'This brings your goal progress down to ${projectedProgress.toStringAsFixed(0)}%.';
    }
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
