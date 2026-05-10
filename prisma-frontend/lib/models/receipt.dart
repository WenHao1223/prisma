enum ReceiptStatus { pending, completed, failed, cancelled }

enum PaymentMethod { creditCard, debitCard, bank, wallet, other }

class Receipt {
  final String id;
  final String transactionId;
  final double amount;
  final String currency;
  final DateTime dateTime;
  final String description;
  final String category;
  final ReceiptStatus status;
  final String? serviceProvider;
  final String? userAccountDetails;
  final PaymentMethod paymentMethod;
  final String? notes;

  Receipt({
    required this.id,
    required this.transactionId,
    required this.amount,
    required this.currency,
    required this.dateTime,
    required this.description,
    required this.category,
    required this.status,
    this.serviceProvider,
    this.userAccountDetails,
    required this.paymentMethod,
    this.notes,
  });

  bool get isPending => status == ReceiptStatus.pending;
  bool get isCompleted => status == ReceiptStatus.completed;
  bool get isFailed => status == ReceiptStatus.failed;

  Map<String, dynamic> toMap() => {
    'id': id,
    'transactionId': transactionId,
    'amount': amount,
    'currency': currency,
    'dateTime': dateTime.toIso8601String(),
    'description': description,
    'category': category,
    'status': status.name,
    'serviceProvider': serviceProvider,
    'userAccountDetails': userAccountDetails,
    'paymentMethod': paymentMethod.name,
    'notes': notes,
  };

  factory Receipt.fromMap(Map<String, dynamic> map) => Receipt(
    id: map['id'] as String,
    transactionId: map['transactionId'] as String,
    amount: (map['amount'] as num).toDouble(),
    currency: map['currency'] as String? ?? 'RM',
    dateTime: DateTime.parse(map['dateTime'] as String),
    description: map['description'] as String,
    category: map['category'] as String,
    status: ReceiptStatus.values.firstWhere(
      (e) => e.name == map['status'],
      orElse: () => ReceiptStatus.completed,
    ),
    serviceProvider: map['serviceProvider'] as String?,
    userAccountDetails: map['userAccountDetails'] as String?,
    paymentMethod: PaymentMethod.values.firstWhere(
      (e) => e.name == map['paymentMethod'],
      orElse: () => PaymentMethod.other,
    ),
    notes: map['notes'] as String?,
  );

  Receipt copyWith({
    String? id,
    String? transactionId,
    double? amount,
    String? currency,
    DateTime? dateTime,
    String? description,
    String? category,
    ReceiptStatus? status,
    String? serviceProvider,
    String? userAccountDetails,
    PaymentMethod? paymentMethod,
    String? notes,
  }) {
    return Receipt(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      dateTime: dateTime ?? this.dateTime,
      description: description ?? this.description,
      category: category ?? this.category,
      status: status ?? this.status,
      serviceProvider: serviceProvider ?? this.serviceProvider,
      userAccountDetails: userAccountDetails ?? this.userAccountDetails,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
    );
  }
}
