import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import '../models/supplier.dart';
import '../models/scheduled_payment.dart';
import '../models/supplier_item.dart';
import '../models/transaction.dart';

/// Database service for managing Hive database operations
class DatabaseService {
  static const String _suppliersBoxName = 'suppliers';
  static const String _paymentsBoxName = 'scheduled_payments';
  static const String _itemsBoxName = 'supplier_items';
  static const String _transactionsBoxName = 'transactions';
  static const String _initializedKey = 'initialized';

  Box<Supplier>? _suppliersBox;
  Box<ScheduledPayment>? _paymentsBox;
  Box<SupplierItem>? _itemsBox;
  Box<Transaction>? _transactionsBox;
  Box? _settingsBox;

  /// Initialize Hive and open boxes
  Future<void> init() async {
    await Hive.initFlutter();
    
    // Register adapters
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(SupplierAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(ScheduledPaymentAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(SupplierItemAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(TransactionAdapter());
    }

    // Open boxes
    _suppliersBox = await Hive.openBox<Supplier>(_suppliersBoxName);
    _paymentsBox = await Hive.openBox<ScheduledPayment>(_paymentsBoxName);
    _itemsBox = await Hive.openBox<SupplierItem>(_itemsBoxName);
    _transactionsBox = await Hive.openBox<Transaction>(_transactionsBoxName);
    _settingsBox = await Hive.openBox('settings');

    // Initialize default data if first run
    if (_settingsBox?.get(_initializedKey, defaultValue: false) != true) {
      await _initializeDefaultData();
      await _settingsBox?.put(_initializedKey, true);
    }
  }

  /// Initialize default suppliers
  Future<void> _initializeDefaultData() async {
    final defaultSuppliers = [
      'P & G',
      'JoJo Food Industries',
      'Fauji Foods Limited',
      'RS Food Industry Pvt Ltd',
      'Mayfair',
    ];

    final now = DateTime.now();
    final uuid = const Uuid();
    for (final name in defaultSuppliers) {
      final supplier = Supplier(
        id: uuid.v4(),
        name: name,
        createdDate: now,
        lastUpdatedDate: now,
        dailySale: 0.0,
        dailyPaid: 0.0,
        lastPaymentDaysAgo: 0,
        totalSale: 0.0,
        totalPaid: 0.0,
      );
      await _suppliersBox?.put(supplier.id, supplier);
    }
  }

  // Supplier operations
  Future<void> addSupplier(Supplier supplier) async {
    await _suppliersBox?.put(supplier.id, supplier);
  }

  Future<void> updateSupplier(Supplier supplier) async {
    await _suppliersBox?.put(supplier.id, supplier);
  }

  Future<void> deleteSupplier(String id) async {
    await _suppliersBox?.delete(id);
    // Also delete related items, payments, and transactions
    final items = getAllSupplierItems().where((item) => item.supplierId == id).toList();
    for (final item in items) {
      await deleteSupplierItem(item.id);
    }
    final payments = getAllScheduledPayments().where((p) => p.supplierId == id).toList();
    for (final payment in payments) {
      await deleteScheduledPayment(payment.id);
    }
    final transactions = getAllTransactions().where((t) => t.supplierId == id).toList();
    for (final transaction in transactions) {
      await deleteTransaction(transaction.id);
    }
  }

  List<Supplier> getAllSuppliers() {
    return _suppliersBox?.values.toList() ?? [];
  }

  Supplier? getSupplier(String id) {
    return _suppliersBox?.get(id);
  }

  // ScheduledPayment operations
  Future<void> addScheduledPayment(ScheduledPayment payment) async {
    await _paymentsBox?.put(payment.id, payment);
  }

  Future<void> updateScheduledPayment(ScheduledPayment payment) async {
    await _paymentsBox?.put(payment.id, payment);
  }

  Future<void> deleteScheduledPayment(String id) async {
    await _paymentsBox?.delete(id);
  }

  List<ScheduledPayment> getAllScheduledPayments() {
    return _paymentsBox?.values.toList() ?? [];
  }

  ScheduledPayment? getScheduledPayment(String id) {
    return _paymentsBox?.get(id);
  }

  // SupplierItem operations
  Future<void> addSupplierItem(SupplierItem item) async {
    await _itemsBox?.put(item.id, item);
  }

  Future<void> updateSupplierItem(SupplierItem item) async {
    await _itemsBox?.put(item.id, item);
  }

  Future<void> deleteSupplierItem(String id) async {
    await _itemsBox?.delete(id);
  }

  List<SupplierItem> getAllSupplierItems() {
    return _itemsBox?.values.toList() ?? [];
  }

  List<SupplierItem> getSupplierItems(String supplierId) {
    return _itemsBox?.values.where((item) => item.supplierId == supplierId).toList() ?? [];
  }

  SupplierItem? getSupplierItem(String id) {
    return _itemsBox?.get(id);
  }

  // Transaction operations
  Future<void> addTransaction(Transaction transaction) async {
    await _transactionsBox?.put(transaction.id, transaction);
  }

  Future<void> updateTransaction(Transaction transaction) async {
    await _transactionsBox?.put(transaction.id, transaction);
  }

  Future<void> deleteTransaction(String id) async {
    await _transactionsBox?.delete(id);
  }

  List<Transaction> getAllTransactions() {
    return _transactionsBox?.values.toList() ?? [];
  }

  List<Transaction> getTransactionsForSupplier(String supplierId) {
    return _transactionsBox?.values
            .where((t) => t.supplierId == supplierId)
            .toList() ??
        [];
  }

  List<Transaction> getTransactionsForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _transactionsBox?.values
            .where((t) =>
                t.transactionDate.isAfter(startOfDay.subtract(const Duration(milliseconds: 1))) &&
                t.transactionDate.isBefore(endOfDay))
            .toList() ??
        [];
  }

  List<Transaction> getTransactionsForSupplierAndDate(String supplierId, DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _transactionsBox?.values
            .where((t) =>
                t.supplierId == supplierId &&
                t.transactionDate.isAfter(startOfDay.subtract(const Duration(milliseconds: 1))) &&
                t.transactionDate.isBefore(endOfDay))
            .toList() ??
        [];
  }

  Transaction? getTransaction(String id) {
    return _transactionsBox?.get(id);
  }

  /// Close all boxes
  Future<void> close() async {
    await _suppliersBox?.close();
    await _paymentsBox?.close();
    await _itemsBox?.close();
    await _transactionsBox?.close();
    await _settingsBox?.close();
  }
}

/// TypeAdapter for Supplier
class SupplierAdapter extends TypeAdapter<Supplier> {
  @override
  final int typeId = 0;

  @override
  Supplier read(BinaryReader reader) {
    return Supplier(
      id: reader.readString(),
      name: reader.readString(),
      createdDate: DateTime.parse(reader.readString()),
      lastUpdatedDate: DateTime.parse(reader.readString()),
      dailySale: reader.readDouble(),
      dailyPaid: reader.readDouble(),
      lastPaymentDaysAgo: reader.readInt(),
      totalSale: reader.readDouble(),
      totalPaid: reader.readDouble(),
      receiptImagePath: reader.readBool() ? reader.readString() : null,
    );
  }

  @override
  void write(BinaryWriter writer, Supplier obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeString(obj.createdDate.toIso8601String());
    writer.writeString(obj.lastUpdatedDate.toIso8601String());
    writer.writeDouble(obj.dailySale);
    writer.writeDouble(obj.dailyPaid);
    writer.writeInt(obj.lastPaymentDaysAgo);
    writer.writeDouble(obj.totalSale);
    writer.writeDouble(obj.totalPaid);
    writer.writeBool(obj.receiptImagePath != null);
    if (obj.receiptImagePath != null) {
      writer.writeString(obj.receiptImagePath!);
    }
  }
}

/// TypeAdapter for ScheduledPayment
class ScheduledPaymentAdapter extends TypeAdapter<ScheduledPayment> {
  @override
  final int typeId = 1;

  @override
  ScheduledPayment read(BinaryReader reader) {
    return ScheduledPayment(
      id: reader.readString(),
      supplierId: reader.readString(),
      scheduledDate: DateTime.parse(reader.readString()),
      amount: reader.readDouble(),
      isCompleted: reader.readBool(),
    );
  }

  @override
  void write(BinaryWriter writer, ScheduledPayment obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.supplierId);
    writer.writeString(obj.scheduledDate.toIso8601String());
    writer.writeDouble(obj.amount);
    writer.writeBool(obj.isCompleted);
  }
}

/// TypeAdapter for SupplierItem
class SupplierItemAdapter extends TypeAdapter<SupplierItem> {
  @override
  final int typeId = 2;

  @override
  SupplierItem read(BinaryReader reader) {
    return SupplierItem(
      id: reader.readString(),
      supplierId: reader.readString(),
      itemName: reader.readString(),
      unitPrice: reader.readDouble(),
      quantity: reader.readInt(),
    );
  }

  @override
  void write(BinaryWriter writer, SupplierItem obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.supplierId);
    writer.writeString(obj.itemName);
    writer.writeDouble(obj.unitPrice);
    writer.writeInt(obj.quantity);
  }
}

/// TypeAdapter for Transaction
class TransactionAdapter extends TypeAdapter<Transaction> {
  @override
  final int typeId = 3;

  @override
  Transaction read(BinaryReader reader) {
    return Transaction(
      id: reader.readString(),
      supplierId: reader.readString(),
      transactionDate: DateTime.parse(reader.readString()),
      amount: reader.readDouble(),
      type: TransactionType.values[reader.readInt()],
      receiptImagePath: reader.readBool() ? reader.readString() : null,
      notes: reader.readBool() ? reader.readString() : null,
      createdDate: DateTime.parse(reader.readString()),
    );
  }

  @override
  void write(BinaryWriter writer, Transaction obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.supplierId);
    writer.writeString(obj.transactionDate.toIso8601String());
    writer.writeDouble(obj.amount);
    writer.writeInt(obj.type.index);
    writer.writeBool(obj.receiptImagePath != null);
    if (obj.receiptImagePath != null) {
      writer.writeString(obj.receiptImagePath!);
    }
    writer.writeBool(obj.notes != null);
    if (obj.notes != null) {
      writer.writeString(obj.notes!);
    }
    writer.writeString(obj.createdDate.toIso8601String());
  }
}

