/// ScheduledPayment model representing a scheduled payment for a supplier
class ScheduledPayment {
  String id;
  String supplierId;
  DateTime scheduledDate;
  double amount;
  bool isCompleted;

  ScheduledPayment({
    required this.id,
    required this.supplierId,
    required this.scheduledDate,
    required this.amount,
    this.isCompleted = false,
  });

  /// Create ScheduledPayment from JSON map
  factory ScheduledPayment.fromJson(Map<String, dynamic> json) {
    return ScheduledPayment(
      id: json['id'] as String,
      supplierId: json['supplierId'] as String,
      scheduledDate: DateTime.parse(json['scheduledDate'] as String),
      amount: (json['amount'] as num).toDouble(),
      isCompleted: json['isCompleted'] as bool? ?? false,
    );
  }

  /// Convert ScheduledPayment to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierId': supplierId,
      'scheduledDate': scheduledDate.toIso8601String(),
      'amount': amount,
      'isCompleted': isCompleted,
    };
  }

  /// Create a copy of ScheduledPayment with updated fields
  ScheduledPayment copyWith({
    String? id,
    String? supplierId,
    DateTime? scheduledDate,
    double? amount,
    bool? isCompleted,
  }) {
    return ScheduledPayment(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      amount: amount ?? this.amount,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  /// Get days remaining until scheduled date
  int getDaysRemaining() {
    final now = DateTime.now();
    final difference = scheduledDate.difference(now).inDays;
    return difference;
  }
}

