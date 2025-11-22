// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:kohinoor/app.dart';
import 'package:kohinoor/services/database_service.dart';
import 'package:kohinoor/services/notification_service.dart';
import 'package:kohinoor/providers/supplier_provider.dart';
import 'package:kohinoor/providers/scheduled_payment_provider.dart';
import 'package:kohinoor/providers/supplier_item_provider.dart';

void main() {
  testWidgets('App loads successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    final databaseService = DatabaseService();
    final notificationService = NotificationService();
    
    await tester.pumpWidget(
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
        ],
        child: const App(),
      ),
    );

    // Verify that the app loads (splash screen should be visible)
    expect(find.text('Supplier Payments'), findsOneWidget);
  });
}
