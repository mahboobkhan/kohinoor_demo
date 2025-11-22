import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/database_service.dart';
import 'services/notification_service.dart';
import 'providers/supplier_provider.dart';
import 'providers/scheduled_payment_provider.dart';
import 'providers/supplier_item_provider.dart';
import 'providers/transaction_provider.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  final databaseService = DatabaseService();
  final notificationService = NotificationService();

  try {
    // Initialize database
    await databaseService.init();

    // Initialize notifications
    await notificationService.init();
  } catch (e) {
    debugPrint('Error initializing services: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => SupplierProvider(databaseService),
        ),
        ChangeNotifierProvider(
          create: (_) => ScheduledPaymentProvider(databaseService, notificationService),
        ),
        ChangeNotifierProvider(
          create: (_) => SupplierItemProvider(databaseService),
        ),
        ChangeNotifierProvider(
          create: (_) => TransactionProvider(databaseService),
        ),
      ],
      child: const App(),
    ),
  );
}
