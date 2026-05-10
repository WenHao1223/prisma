class TransactionModel {
  final String merchant;
  final double amount;
  final String category;
  final DateTime timestamp;

  TransactionModel({
    required this.merchant,
    required this.amount,
    required this.category,
    required this.timestamp,
  });
}