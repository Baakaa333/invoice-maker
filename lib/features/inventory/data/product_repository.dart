import '../../../../core/database/app_database.dart';

class Product {
  const Product({
    this.id,
    required this.name,
    this.sku = '',
    this.unit = 'pcs',
    this.purchasePrice = 0.0,
    this.sellingPrice = 0.0,
    this.stockQty = 0.0,
    this.lowStockThreshold = 5.0,
    required this.createdAt,
  });

  static const List<String> standardUnits = [
    'pcs',
    'kg',
    'ltr',
    'box',
    'pkt',
    'mtr',
    'doz',
  ];

  final int? id;
  final String name;
  final String sku;
  final String unit;
  final double purchasePrice;
  final double sellingPrice;
  final double stockQty;
  final double lowStockThreshold;
  final DateTime createdAt;

  bool get isLowStock => stockQty <= lowStockThreshold;
  double get stockCostValue => (stockQty < 0 ? 0 : stockQty) * purchasePrice;
  double get stockSaleValue => (stockQty < 0 ? 0 : stockQty) * sellingPrice;

  Product copyWith({
    int? id,
    String? name,
    String? sku,
    String? unit,
    double? purchasePrice,
    double? sellingPrice,
    double? stockQty,
    double? lowStockThreshold,
    DateTime? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      unit: unit ?? this.unit,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      stockQty: stockQty ?? this.stockQty,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, Object?> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'name': name.trim(),
      'sku': sku.trim().isEmpty ? null : sku.trim(),
      'unit': unit.trim().isEmpty ? 'pcs' : unit.trim(),
      'purchase_price': purchasePrice,
      'selling_price': sellingPrice,
      'stock_qty': stockQty,
      'low_stock_threshold': lowStockThreshold,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Product.fromMap(Map<String, Object?> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name']! as String,
      sku: (map['sku'] as String?) ?? '',
      unit: (map['unit'] as String?) ?? 'pcs',
      purchasePrice: (map['purchase_price'] as num?)?.toDouble() ?? 0.0,
      sellingPrice: (map['selling_price'] as num?)?.toDouble() ?? 0.0,
      stockQty: (map['stock_qty'] as num?)?.toDouble() ?? 0.0,
      lowStockThreshold:
          (map['low_stock_threshold'] as num?)?.toDouble() ?? 5.0,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '') ??
              DateTime.now(),
    );
  }
}

class ProductRepository {
  const ProductRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Future<List<Product>> getAllProducts({
    String? searchQuery,
    bool lowStockOnly = false,
  }) async {
    final db = await _appDatabase.database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    final q = searchQuery?.trim();
    if (q != null && q.isNotEmpty) {
      whereClauses.add('(name LIKE ? OR sku LIKE ?)');
      whereArgs.addAll(['%$q%', '%$q%']);
    }
    if (lowStockOnly) {
      whereClauses.add('stock_qty <= low_stock_threshold');
    }

    final rows = await db.query(
      AppDatabase.tableProducts,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<int> createProduct(Product product) async {
    final db = await _appDatabase.database;
    return db.insert(AppDatabase.tableProducts, product.toMap());
  }

  Future<void> updateProduct(Product product) async {
    final id = product.id;
    if (id == null) throw ArgumentError('Product id is required for update.');
    final db = await _appDatabase.database;
    await db.update(
      AppDatabase.tableProducts,
      product.toMap(),
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> adjustStock(int id, double delta) async {
    final db = await _appDatabase.database;
    await db.rawUpdate(
      'UPDATE ${AppDatabase.tableProducts} SET stock_qty = stock_qty + ? WHERE id = ?',
      [delta, id],
    );
  }

  Future<void> deleteProduct(int id) async {
    final db = await _appDatabase.database;
    await db.delete(
      AppDatabase.tableProducts,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
