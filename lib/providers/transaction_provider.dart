import 'package:flutter/foundation.dart';
import '../models/transaction.dart';
import '../services/database_service.dart';

/// Provider for managing transaction state and operations
class TransactionProvider with ChangeNotifier {
  final DatabaseService _databaseService;
  List<Transaction> _transactions = [];
  bool _isLoading = false;

  TransactionProvider(this._databaseService);

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;

  /// Load all transactions from database
  Future<void> loadTransactions() async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = _databaseService.getAllTransactions();
      _transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    } catch (e) {
      debugPrint('Error loading transactions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load transactions for a specific supplier
  Future<void> loadTransactionsForSupplier(String supplierId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = _databaseService.getTransactionsForSupplier(supplierId);
      _transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    } catch (e) {
      debugPrint('Error loading supplier transactions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load transactions for a specific date
  Future<void> loadTransactionsForDate(DateTime date) async {
    _isLoading = true;
    notifyListeners();

    try {
      _transactions = _databaseService.getTransactionsForDate(date);
      _transactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    } catch (e) {
      debugPrint('Error loading date transactions: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new transaction
  Future<void> addTransaction(Transaction transaction) async {
    try {
      await _databaseService.addTransaction(transaction);
      await loadTransactions();
    } catch (e) {
      debugPrint('Error adding transaction: $e');
      rethrow;
    }
  }

  /// Update an existing transaction
  Future<void> updateTransaction(Transaction transaction) async {
    try {
      await _databaseService.updateTransaction(transaction);
      await loadTransactions();
    } catch (e) {
      debugPrint('Error updating transaction: $e');
      rethrow;
    }
  }

  /// Delete a transaction
  Future<void> deleteTransaction(String id) async {
    try {
      await _databaseService.deleteTransaction(id);
      await loadTransactions();
    } catch (e) {
      debugPrint('Error deleting transaction: $e');
      rethrow;
    }
  }

  /// Get transaction by ID
  Transaction? getTransactionById(String id) {
    try {
      return _transactions.firstWhere((t) => t.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get total sales for a supplier
  double getTotalSalesForSupplier(String supplierId) {
    return _transactions
        .where((t) => t.supplierId == supplierId && t.type == TransactionType.sale)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get total payments for a supplier
  double getTotalPaymentsForSupplier(String supplierId) {
    return _transactions
        .where((t) => t.supplierId == supplierId && t.type == TransactionType.payment)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get total sales for a date
  double getTotalSalesForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _transactions
        .where((t) =>
            t.type == TransactionType.sale &&
            t.transactionDate.isAfter(startOfDay.subtract(const Duration(milliseconds: 1))) &&
            t.transactionDate.isBefore(endOfDay))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get total payments for a date
  double getTotalPaymentsForDate(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));
    return _transactions
        .where((t) =>
            t.type == TransactionType.payment &&
            t.transactionDate.isAfter(startOfDay.subtract(const Duration(milliseconds: 1))) &&
            t.transactionDate.isBefore(endOfDay))
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get unique dates that have transactions
  List<DateTime> getUniqueTransactionDates() {
    final dates = _transactions.map((t) {
      return DateTime(t.transactionDate.year, t.transactionDate.month, t.transactionDate.day);
    }).toSet().toList();
    dates.sort((a, b) => b.compareTo(a));
    return dates;
  }
}

