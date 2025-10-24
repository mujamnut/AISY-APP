class Inventory {
  final String id;
  final String name;
  final String? description;
  final String category;
  final double price;
  final int quantity;
  final String? supplier;
  final DateTime? expiryDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Inventory({
    required this.id,
    required this.name,
    this.description,
    required this.category,
    required this.price,
    required this.quantity,
    this.supplier,
    this.expiryDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Inventory.fromMap(Map<String, dynamic> map) {
    return Inventory(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
      category: map['category'] as String,
      price: double.tryParse(map['price'].toString()) ?? 0.0,
      quantity: map['quantity'] as int? ?? 0,
      supplier: map['supplier'] as String?,
      expiryDate: map['expiry_date'] != null
          ? DateTime.tryParse(map['expiry_date'].toString())
          : null,
      createdAt: DateTime.parse(map['created_at'].toString()),
      updatedAt: DateTime.parse(map['updated_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'quantity': quantity,
      'supplier': supplier,
      'expiry_date': expiryDate?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Helper method to check if item is in stock
  bool get isInStock => quantity > 0;

  // Helper method to check if item is low stock (less than 10)
  bool get isLowStock => quantity < 10;

  // Helper method to check if item is expired
  bool get isExpired {
    if (expiryDate == null) return false;
    return DateTime.now().isAfter(expiryDate!);
  }

  // Helper method to get stock status
  String get stockStatus {
    if (quantity == 0) return 'Out of Stock';
    if (isLowStock) return 'Low Stock';
    return 'In Stock';
  }
}
