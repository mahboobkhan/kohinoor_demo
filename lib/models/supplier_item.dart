/// SupplierItem model representing an item related to a supplier
class SupplierItem {
  String id;
  String supplierId;
  String itemName;
  double unitPrice;
  int quantity;

  SupplierItem({
    required this.id,
    required this.supplierId,
    required this.itemName,
    required this.unitPrice,
    required this.quantity,
  });

  /// Get total value of this item (unitPrice * quantity)
  double get totalValue => unitPrice * quantity;

  /// Create SupplierItem from JSON map
  factory SupplierItem.fromJson(Map<String, dynamic> json) {
    return SupplierItem(
      id: json['id'] as String,
      supplierId: json['supplierId'] as String,
      itemName: json['itemName'] as String,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      quantity: json['quantity'] as int,
    );
  }

  /// Convert SupplierItem to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierId': supplierId,
      'itemName': itemName,
      'unitPrice': unitPrice,
      'quantity': quantity,
    };
  }

  /// Create a copy of SupplierItem with updated fields
  SupplierItem copyWith({
    String? id,
    String? supplierId,
    String? itemName,
    double? unitPrice,
    int? quantity,
  }) {
    return SupplierItem(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      itemName: itemName ?? this.itemName,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
    );
  }
}

