enum TransactionType { income, expense }
enum TransactionCategory {
  salary,
  food,
  transport,
  entertainment,
  shopping,
  utilities,
  healthcare,
  education,
  other,
}

class Transaction {
  final String id;
  final String title;
  final double amount;
  final TransactionType type;
  final TransactionCategory category;
  final DateTime date;
  final String description;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.description = '',
  });

  bool get isExpense => type == TransactionType.expense;

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'type': type.name,
        'category': category.name,
        'date': date.toIso8601String(),
        'description': description,
      };

  factory Transaction.fromMap(Map<String, dynamic> map) => Transaction(
        id: map['id'] as String,
        title: map['title'] as String,
        amount: (map['amount'] as num).toDouble(),
        type: TransactionType.values.byName(map['type'] as String),
        category:
            TransactionCategory.values.byName(map['category'] as String),
        date: DateTime.parse(map['date'] as String),
        description: map['description'] as String? ?? '',
      );
}
