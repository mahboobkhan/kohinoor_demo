/// Transaction model representing a sale or payment transaction for a supplier
class Transaction {
  String id;
  String supplierId;
  DateTime transactionDate;
  double amount;
  TransactionType type; // Sale or Payment
  String? receiptImagePath;
  String? notes;
  DateTime createdDate;

  Transaction({
    required this.id,
    required this.supplierId,
    required this.transactionDate,
    required this.amount,
    required this.type,
    this.receiptImagePath,
    this.notes,
    required this.createdDate,
  });

  /// Create Transaction from JSON map
  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      supplierId: json['supplierId'] as String,
      transactionDate: DateTime.parse(json['transactionDate'] as String),
      amount: (json['amount'] as num).toDouble(),
      type: TransactionType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => TransactionType.payment,
      ),
      receiptImagePath: json['receiptImagePath'] as String?,
      notes: json['notes'] as String?,
      createdDate: DateTime.parse(json['createdDate'] as String),
    );
  }

  /// Convert Transaction to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierId': supplierId,
      'transactionDate': transactionDate.toIso8601String(),
      'amount': amount,
      'type': type.toString(),
      'receiptImagePath': receiptImagePath,
      'notes': notes,
      'createdDate': createdDate.toIso8601String(),
    };
  }

  /// Create a copy of Transaction with updated fields
  Transaction copyWith({
    String? id,
    String? supplierId,
    DateTime? transactionDate,
    double? amount,
    TransactionType? type,
    String? receiptImagePath,
    String? notes,
    DateTime? createdDate,
  }) {
    return Transaction(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      transactionDate: transactionDate ?? this.transactionDate,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
      notes: notes ?? this.notes,
      createdDate: createdDate ?? this.createdDate,
    );
  }
}

/// Transaction type enum
enum TransactionType {
  sale,
  payment,
}

