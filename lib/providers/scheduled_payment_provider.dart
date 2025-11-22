import 'package:flutter/foundation.dart';
import '../models/scheduled_payment.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';

/// Provider for managing scheduled payment state and operations
class ScheduledPaymentProvider with ChangeNotifier {
  final DatabaseService _databaseService;
  final NotificationService _notificationService;
  List<ScheduledPayment> _payments = [];
  bool _isLoading = false;

  ScheduledPaymentProvider(this._databaseService, this._notificationService);

  List<ScheduledPayment> get payments => _payments;
  List<ScheduledPayment> get upcomingPayments => _payments.where((p) => !p.isCompleted).toList();
  bool get isLoading => _isLoading;

  /// Load all scheduled payments from database
  Future<void> loadPayments() async {
    _isLoading = true;
    notifyListeners();

    try {
      _payments = _databaseService.getAllScheduledPayments();
      _payments.sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
      
      // Update notifications
      await _notificationService.schedulePaymentNotifications(upcomingPayments);
    } catch (e) {
      debugPrint('Error loading payments: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a new scheduled payment
  Future<void> addScheduledPayment(ScheduledPayment payment) async {
    try {
      await _databaseService.addScheduledPayment(payment);
      await loadPayments();
    } catch (e) {
      debugPrint('Error adding scheduled payment: $e');
      rethrow;
    }
  }

  /// Update an existing scheduled payment
  Future<void> updateScheduledPayment(ScheduledPayment payment) async {
    try {
      await _databaseService.updateScheduledPayment(payment);
      await loadPayments();
    } catch (e) {
      debugPrint('Error updating scheduled payment: $e');
      rethrow;
    }
  }

  /// Delete a scheduled payment
  Future<void> deleteScheduledPayment(String id) async {
    try {
      await _databaseService.deleteScheduledPayment(id);
      await loadPayments();
    } catch (e) {
      debugPrint('Error deleting scheduled payment: $e');
      rethrow;
    }
  }

  /// Get scheduled payment by ID
  ScheduledPayment? getPaymentById(String id) {
    try {
      return _payments.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Get upcoming payments for the next N days
  List<ScheduledPayment> getUpcomingPaymentsForNextNDays(int days) {
    final now = DateTime.now();
    final endDate = now.add(Duration(days: days));
    
    return upcomingPayments.where((payment) {
      return payment.scheduledDate.isAfter(now) && 
             payment.scheduledDate.isBefore(endDate);
    }).toList();
  }

  /// Mark a payment as completed
  Future<void> markPaymentAsCompleted(String paymentId) async {
    try {
      final payment = getPaymentById(paymentId);
      if (payment == null) return;

      final updated = payment.copyWith(isCompleted: true);
      await updateScheduledPayment(updated);
    } catch (e) {
      debugPrint('Error marking payment as completed: $e');
      rethrow;
    }
  }

  /// Get payments for a specific supplier
  List<ScheduledPayment> getPaymentsForSupplier(String supplierId) {
    return _payments.where((p) => p.supplierId == supplierId).toList();
  }
}

