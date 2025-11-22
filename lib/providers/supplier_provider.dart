import 'package:flutter/foundation.dart';
import '../models/supplier.dart';
import '../services/database_service.dart';

/// Provider for managing supplier state and operations
class SupplierProvider with ChangeNotifier {
  final DatabaseService _databaseService;
  List<Supplier> _suppliers = [];
  bool _isLoading = false;

  SupplierProvider(this._databaseService);

  List<Supplier> get suppliers => _suppliers;
  bool get isLoading => _isLoading;

  /// Load all suppliers from database
  Future<void> loadSuppliers() async {
    _isLoading = true;
    notifyListeners();

    try {
      _suppliers = _databaseService.getAllSuppliers();
      _suppliers.sort((a, b) => a.name.compareTo(b.name));
    } catch (e) {
      debugPrint('Error loading suppliers: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new supplier
  Future<void> addSupplier(Supplier supplier) async {
    try {
      await _databaseService.addSupplier(supplier);
      await loadSuppliers();
    } catch (e) {
      debugPrint('Error adding supplier: $e');
      rethrow;
    }
  }

  /// Update an existing supplier
  Future<void> updateSupplier(Supplier supplier) async {
    try {
      final updated = supplier.copyWith(
        lastUpdatedDate: DateTime.now(),
      );
      await _databaseService.updateSupplier(updated);
      await loadSuppliers();
    } catch (e) {
      debugPrint('Error updating supplier: $e');
      rethrow;
    }
  }

  /// Delete a supplier
  Future<void> deleteSupplier(String id) async {
    try {
      await _databaseService.deleteSupplier(id);
      await loadSuppliers();
    } catch (e) {
      debugPrint('Error deleting supplier: $e');
      rethrow;
    }
  }

  /// Get supplier by ID
  Supplier? getSupplierById(String id) {
    try {
      return _suppliers.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get today's total sale across all suppliers
  double getTodayTotalSale() {
    return _suppliers.fold(0.0, (sum, supplier) => sum + supplier.dailySale);
  }

  /// Get today's total paid across all suppliers
  double getTodayTotalPaid() {
    return _suppliers.fold(0.0, (sum, supplier) => sum + supplier.dailyPaid);
  }

  /// Get list of suppliers who have paid today (dailyPaid > 0)
  List<Supplier> getTodayPaidSuppliers() {
    return _suppliers.where((supplier) => supplier.dailyPaid > 0).toList();
  }

  /// Update daily sale and paid amounts for a supplier
  Future<void> updateDailySaleAndPaid(String supplierId, double sale, double paid) async {
    try {
      final supplier = getSupplierById(supplierId);
      if (supplier == null) return;

      final updated = supplier.copyWith(
        dailySale: sale,
        dailyPaid: paid,
        totalSale: supplier.totalSale + (sale - supplier.dailySale),
        totalPaid: supplier.totalPaid + (paid - supplier.dailyPaid),
        lastUpdatedDate: DateTime.now(),
        lastPaymentDaysAgo: paid > 0 ? 0 : supplier.lastPaymentDaysAgo,
      );

      await updateSupplier(updated);
    } catch (e) {
      debugPrint('Error updating daily sale/paid: $e');
      rethrow;
    }
  }

  /// Reset daily values (call this at start of new day if needed)
  Future<void> resetDailyValues() async {
    for (final supplier in _suppliers) {
      if (supplier.dailySale > 0 || supplier.dailyPaid > 0) {
        final updated = supplier.copyWith(
          dailySale: 0.0,
          dailyPaid: 0.0,
          lastUpdatedDate: DateTime.now(),
        );
        await _databaseService.updateSupplier(updated);
      }
    }
    await loadSuppliers();
  }
}

