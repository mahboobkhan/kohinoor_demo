/// Supplier model representing a supplier with payment and sales tracking
class Supplier {
  String id;
  String name;
  DateTime createdDate;
  DateTime lastUpdatedDate;
  double dailySale;
  double dailyPaid;
  int lastPaymentDaysAgo;
  double totalSale;
  double totalPaid;
  String? receiptImagePath;

  Supplier({
    required this.id,
    required this.name,
    required this.createdDate,
    required this.lastUpdatedDate,
    this.dailySale = 0.0,
    this.dailyPaid = 0.0,
    this.lastPaymentDaysAgo = 0,
    this.totalSale = 0.0,
    this.totalPaid = 0.0,
    this.receiptImagePath,
  });

  /// Create Supplier from JSON map
  factory Supplier.fromJson(Map<String, dynamic> json) {
    return Supplier(
      id: json['id'] as String,
      name: json['name'] as String,
      createdDate: DateTime.parse(json['createdDate'] as String),
      lastUpdatedDate: DateTime.parse(json['lastUpdatedDate'] as String),
      dailySale: (json['dailySale'] as num?)?.toDouble() ?? 0.0,
      dailyPaid: (json['dailyPaid'] as num?)?.toDouble() ?? 0.0,
      lastPaymentDaysAgo: json['lastPaymentDaysAgo'] as int? ?? 0,
      totalSale: (json['totalSale'] as num?)?.toDouble() ?? 0.0,
      totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0.0,
      receiptImagePath: json['receiptImagePath'] as String?,
    );
  }

  /// Convert Supplier to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'createdDate': createdDate.toIso8601String(),
      'lastUpdatedDate': lastUpdatedDate.toIso8601String(),
      'dailySale': dailySale,
      'dailyPaid': dailyPaid,
      'lastPaymentDaysAgo': lastPaymentDaysAgo,
      'totalSale': totalSale,
      'totalPaid': totalPaid,
      'receiptImagePath': receiptImagePath,
    };
  }

  /// Create a copy of Supplier with updated fields
  Supplier copyWith({
    String? id,
    String? name,
    DateTime? createdDate,
    DateTime? lastUpdatedDate,
    double? dailySale,
    double? dailyPaid,
    int? lastPaymentDaysAgo,
    double? totalSale,
    double? totalPaid,
    String? receiptImagePath,
  }) {
    return Supplier(
      id: id ?? this.id,
      name: name ?? this.name,
      createdDate: createdDate ?? this.createdDate,
      lastUpdatedDate: lastUpdatedDate ?? this.lastUpdatedDate,
      dailySale: dailySale ?? this.dailySale,
      dailyPaid: dailyPaid ?? this.dailyPaid,
      lastPaymentDaysAgo: lastPaymentDaysAgo ?? this.lastPaymentDaysAgo,
      totalSale: totalSale ?? this.totalSale,
      totalPaid: totalPaid ?? this.totalPaid,
      receiptImagePath: receiptImagePath ?? this.receiptImagePath,
    );
  }
}

