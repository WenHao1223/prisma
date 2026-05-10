import 'transaction.dart';

class FinancialSummary {
  final double totalEarnings;
  final double totalExpenses;
  final double totalDebt;
  final double savings;
  final double monthlyBudget;
  final double monthlySpending;
  final double goalProgress; // 0.0 - 100.0
  final String goalDescription;
  final List<Transaction> recentTransactions;

  FinancialSummary({
    required this.totalEarnings,
    required this.totalExpenses,
    required this.totalDebt,
    required this.savings,
    required this.monthlyBudget,
    required this.monthlySpending,
    required this.goalProgress,
    required this.goalDescription,
    required this.recentTransactions,
  });

  double get balance => totalEarnings - totalExpenses;
  double get budgetRemaining =>
      (monthlyBudget - monthlySpending).clamp(0, monthlyBudget);
  bool get isOverBudget => monthlySpending > monthlyBudget;

  Map<String, dynamic> toMap() => {
        'totalEarnings': totalEarnings,
        'totalExpenses': totalExpenses,
        'totalDebt': totalDebt,
        'savings': savings,
        'monthlyBudget': monthlyBudget,
        'monthlySpending': monthlySpending,
        'goalProgress': goalProgress,
        'goalDescription': goalDescription,
        'recentTransactions':
            recentTransactions.map((t) => t.toMap()).toList(),
      };

  factory FinancialSummary.fromMap(Map<String, dynamic> map) =>
      FinancialSummary(
        totalEarnings: (map['totalEarnings'] as num).toDouble(),
        totalExpenses: (map['totalExpenses'] as num).toDouble(),
        totalDebt: (map['totalDebt'] as num).toDouble(),
        savings: (map['savings'] as num).toDouble(),
        monthlyBudget: (map['monthlyBudget'] as num).toDouble(),
        monthlySpending: (map['monthlySpending'] as num).toDouble(),
        goalProgress: (map['goalProgress'] as num).toDouble(),
        goalDescription: map['goalDescription'] as String,
        recentTransactions: (map['recentTransactions'] as List)
            .map((t) => Transaction.fromMap(t as Map<String, dynamic>))
            .toList(),
      );
}
