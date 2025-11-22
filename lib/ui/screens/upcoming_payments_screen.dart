import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/scheduled_payment_provider.dart';
import '../../providers/supplier_provider.dart';
import '../../models/scheduled_payment.dart';
import 'package:intl/intl.dart';

/// Screen for viewing upcoming payments
class UpcomingPaymentsScreen extends StatelessWidget {
  const UpcomingPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final paymentProvider = context.watch<ScheduledPaymentProvider>();
    final supplierProvider = context.read<SupplierProvider>();
    final upcoming = paymentProvider.upcomingPayments;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Upcoming Payments'),
      ),
      body: paymentProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : upcoming.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.schedule, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No upcoming payments',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: upcoming.length,
                  itemBuilder: (context, index) {
                    final payment = upcoming[index];
                    final supplier = supplierProvider.getSupplierById(payment.supplierId);
                    return _buildPaymentCard(context, payment, supplier?.name ?? 'Unknown', paymentProvider);
                  },
                ),
    );
  }

  Widget _buildPaymentCard(
    BuildContext context,
    ScheduledPayment payment,
    String supplierName,
    ScheduledPaymentProvider provider,
  ) {
    final daysRemaining = payment.getDaysRemaining();
    final isOverdue = daysRemaining < 0;
    final isDueSoon = daysRemaining <= 3 && daysRemaining >= 0;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      color: isOverdue
          ? Colors.red[50]
          : isDueSoon
              ? Colors.orange[50]
              : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isOverdue
              ? Colors.red
              : isDueSoon
                  ? Colors.orange
                  : Colors.blue,
          child: Text(
            supplierName[0].toUpperCase(),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          supplierName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Amount: PKR ${payment.amount.toStringAsFixed(2)}'),
            Text(
              'Date: ${DateFormat('MMM dd, yyyy').format(payment.scheduledDate)}',
            ),
            Text(
              isOverdue
                  ? 'Overdue by ${-daysRemaining} days'
                  : daysRemaining == 0
                      ? 'Due today'
                      : 'In $daysRemaining days',
              style: TextStyle(
                color: isOverdue
                    ? Colors.red[900]
                    : isDueSoon
                        ? Colors.orange[900]
                        : Colors.grey[600],
                fontWeight: (isOverdue || isDueSoon) ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.check_circle),
              tooltip: 'Mark as Paid',
              color: Colors.green,
              onPressed: () => _markAsPaid(context, payment, provider),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete',
              color: Colors.red,
              onPressed: () => _showDeleteDialog(context, payment, provider),
            ),
          ],
        ),
      ),
    );
  }

  void _markAsPaid(BuildContext context, ScheduledPayment payment, ScheduledPaymentProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Paid'),
        content: Text('Mark payment of PKR ${payment.amount.toStringAsFixed(2)} as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await provider.markPaymentAsCompleted(payment.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Payment marked as completed')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            child: const Text('Mark as Paid'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, ScheduledPayment payment, ScheduledPaymentProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Payment'),
        content: const Text('Are you sure you want to delete this scheduled payment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await provider.deleteScheduledPayment(payment.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Payment deleted')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

