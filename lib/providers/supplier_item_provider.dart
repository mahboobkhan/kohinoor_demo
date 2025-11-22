import 'package:flutter/foundation.dart';
import '../models/supplier_item.dart';
import '../services/database_service.dart';

/// Provider for managing supplier items state and operations
class SupplierItemProvider with ChangeNotifier {
  final DatabaseService _databaseService;
  List<SupplierItem> _items = [];
  bool _isLoading = false;

  SupplierItemProvider(this._databaseService);

  List<SupplierItem> get items => _items;
  bool get isLoading => _isLoading;

  /// Load all supplier items from database
  Future<void> loadItems() async {
    _isLoading = true;
    notifyListeners();

    try {
      _items = _databaseService.getAllSupplierItems();
    } catch (e) {
      debugPrint('Error loading supplier items: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load items for a specific supplier
  Future<void> loadItemsForSupplier(String supplierId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _items = _databaseService.getSupplierItems(supplierId);
    } catch (e) {
      debugPrint('Error loading supplier items: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new supplier item
  Future<void> addSupplierItem(SupplierItem item) async {
    try {
      await _databaseService.addSupplierItem(item);
      await loadItemsForSupplier(item.supplierId);
    } catch (e) {
      debugPrint('Error adding supplier item: $e');
      rethrow;
    }
  }

  /// Update an existing supplier item
  Future<void> updateSupplierItem(SupplierItem item) async {
    try {
      await _databaseService.updateSupplierItem(item);
      await loadItemsForSupplier(item.supplierId);
    } catch (e) {
      debugPrint('Error updating supplier item: $e');
      rethrow;
    }
  }

  /// Delete a supplier item
  Future<void> deleteSupplierItem(String id) async {
    try {
      final item = getItemById(id);
      if (item == null) return;

      final supplierId = item.supplierId;
      await _databaseService.deleteSupplierItem(id);
      await loadItemsForSupplier(supplierId);
    } catch (e) {
      debugPrint('Error deleting supplier item: $e');
      rethrow;
    }
  }

  /// Get item by ID
  SupplierItem? getItemById(String id) {
    try {
      return _items.firstWhere((item) => item.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get items for a specific supplier
  List<SupplierItem> getItemsForSupplier(String supplierId) {
    return _items.where((item) => item.supplierId == supplierId).toList();
  }

  /// Get total value of all items for a supplier
  double getTotalValueForSupplier(String supplierId) {
    return getItemsForSupplier(supplierId)
        .fold(0.0, (sum, item) => sum + item.totalValue);
  }
}

