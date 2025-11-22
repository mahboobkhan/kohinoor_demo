import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/supplier_provider.dart';
import '../../providers/scheduled_payment_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../models/transaction.dart';
import 'supplier_detail_screen.dart';
import 'today_paid_receipts_screen.dart';
import 'scheduled_payment_detail_screen.dart';
import 'daily_transactions_screen.dart';
import 'supplier_transactions_screen.dart';
import '../../models/supplier.dart';
import '../../models/scheduled_payment.dart';
import 'package:intl/intl.dart';

/// Home screen with status overview and supplier/payment lists
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }


  void _loadData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SupplierProvider>().loadSuppliers();
        context.read<ScheduledPaymentProvider>().loadPayments();
        context.read<TransactionProvider>().loadTransactions();
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final supplierProvider = context.watch<SupplierProvider>();
    final paymentProvider = context.watch<ScheduledPaymentProvider>();
    final isWide = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supplier Payments'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            tooltip: 'Daily Transactions',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DailyTransactionsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'Today\'s Receipts',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TodayPaidReceiptsScreen(),
                ),
              );
            },
          ),
        ],
        bottom: !isWide
            ? TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Suppliers', icon: Icon(Icons.business)),
                  Tab(text: 'Upcoming Payments', icon: Icon(Icons.schedule)),
                ],
              )
            : null,
      ),
      body: isWide
          ? _buildWideLayout(supplierProvider, paymentProvider)
          : _buildNarrowLayout(supplierProvider, paymentProvider),
    );
  }

  Widget _buildWideLayout(SupplierProvider supplierProvider, ScheduledPaymentProvider paymentProvider) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Column(
            children: [
              _buildStatusSection(supplierProvider, paymentProvider),
              Expanded(child: _buildSuppliersList(supplierProvider)),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 1,
          child: _buildUpcomingPaymentsList(paymentProvider),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout(SupplierProvider supplierProvider, ScheduledPaymentProvider paymentProvider) {
    return Column(
      children: [
        _buildStatusSection(supplierProvider, paymentProvider),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildSuppliersList(supplierProvider),
              _buildUpcomingPaymentsList(paymentProvider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusSection(SupplierProvider supplierProvider, ScheduledPaymentProvider paymentProvider) {
    final transactionProvider = context.read<TransactionProvider>();
    final today = DateTime.now();
    final todaySale = transactionProvider.getTotalSalesForDate(today);
    final todayPaid = transactionProvider.getTotalPaymentsForDate(today);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatusCard(
            'Today\'s Sale',
            todaySale,
            Icons.shopping_cart,
            Colors.blue,
          ),
          _buildStatusCard(
            'Today\'s Paid',
            todayPaid,
            Icons.payment,
            Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(String label, double value, IconData icon, Color color, {bool isCount = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              isCount
                  ? value.toInt().toString()
                  : NumberFormat.currency(symbol: 'PKR ', decimalDigits: 2).format(value),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuppliersList(SupplierProvider supplierProvider) {
    if (supplierProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final suppliers = supplierProvider.suppliers;
    
    return Column(
      children: [
        // Create New Supplier Button
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _navigateToSupplierDetail(null),
              icon: const Icon(Icons.add),
              label: const Text('Create New Supplier'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ),
        // Suppliers List
        Expanded(
          child: suppliers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.business_center, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'No suppliers yet',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: suppliers.length,
                  itemBuilder: (context, index) {
                    return _buildSupplierCard(suppliers[index], supplierProvider);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSupplierCard(Supplier supplier, SupplierProvider provider) {
    final transactionProvider = context.read<TransactionProvider>();
    final today = DateTime.now();
    
    // Calculate from transactions
    final totalSale = transactionProvider.getTotalSalesForSupplier(supplier.id);
    final totalPaid = transactionProvider.getTotalPaymentsForSupplier(supplier.id);
    final todaySale = transactionProvider.transactions
        .where((t) => 
            t.supplierId == supplier.id && 
            t.type == TransactionType.sale &&
            t.transactionDate.year == today.year &&
            t.transactionDate.month == today.month &&
            t.transactionDate.day == today.day)
        .fold(0.0, (sum, t) => sum + t.amount);
    final todayPaid = transactionProvider.transactions
        .where((t) => 
            t.supplierId == supplier.id && 
            t.type == TransactionType.payment &&
            t.transactionDate.year == today.year &&
            t.transactionDate.month == today.month &&
            t.transactionDate.day == today.day)
        .fold(0.0, (sum, t) => sum + t.amount);
    
    // Calculate last payment days ago
    final paymentTransactions = transactionProvider.transactions
        .where((t) => t.supplierId == supplier.id && t.type == TransactionType.payment)
        .toList();
    paymentTransactions.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    final lastPaymentDate = paymentTransactions.isNotEmpty ? paymentTransactions.first.transactionDate : null;
    final lastPaymentDaysAgo = lastPaymentDate != null 
        ? today.difference(DateTime(lastPaymentDate.year, lastPaymentDate.month, lastPaymentDate.day)).inDays
        : 0;
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ListTile(
        title: Text(
          supplier.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            // Today's Sale and Paid
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today Sale',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.blue[700],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          'PKR ${todaySale.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.blue,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.green, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today Paid',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.green[700],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          'PKR ${todayPaid.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Total Sale and Paid
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total Sale: PKR ${totalSale.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.blue[700],
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Total Paid: PKR ${totalPaid.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green[700],
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Last Payment: ${lastPaymentDaysAgo} days ago',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete),
          tooltip: 'Delete',
          color: Colors.red,
          onPressed: () => _showDeleteDialog(supplier, provider),
        ),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SupplierTransactionsScreen(supplier: supplier),
            ),
          );
          // Reload data when returning from transactions screen
          if (mounted) {
            _loadData();
          }
        },
      ),
    );
  }

  Widget _buildInfoChip(String label, Color color) {
    return Chip(
      label: Text(
        label,
        style: const TextStyle(fontSize: 12),
      ),
      backgroundColor: color.withValues(alpha: 0.1),
      labelStyle: TextStyle(color: color),
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  Widget _buildUpcomingPaymentsList(ScheduledPaymentProvider paymentProvider) {
    if (paymentProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final upcoming = paymentProvider.upcomingPayments;
    
    return Column(
      children: [
        // Add Scheduled Payment Button
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ScheduledPaymentDetailScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Scheduled Payment'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ),
        // Payments List
        Expanded(
          child: upcoming.isEmpty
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
                    return _buildPaymentCard(upcoming[index], paymentProvider);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildPaymentCard(ScheduledPayment payment, ScheduledPaymentProvider provider) {
    final supplierProvider = context.read<SupplierProvider>();
    final supplier = supplierProvider.getSupplierById(payment.supplierId);
    final daysRemaining = payment.getDaysRemaining();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      color: daysRemaining <= 3 ? Colors.orange[50] : null,
      child: ListTile(
        title: Text(
          supplier?.name ?? 'Unknown Supplier',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Amount: PKR ${payment.amount.toStringAsFixed(0)}'),
            Text(
              'Date: ${DateFormat('MMM dd, yyyy').format(payment.scheduledDate)}',
            ),
            Text(
              daysRemaining < 0
                  ? 'Overdue by ${-daysRemaining} days'
                  : daysRemaining == 0
                      ? 'Due today'
                      : 'In $daysRemaining days',
              style: TextStyle(
                color: daysRemaining <= 3 ? Colors.orange[900] : Colors.grey[600],
                fontWeight: daysRemaining <= 3 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edit',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ScheduledPaymentDetailScreen(payment: payment),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.check_circle),
              tooltip: 'Mark as Paid',
              onPressed: () => provider.markPaymentAsCompleted(payment.id),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete',
              onPressed: () => _showDeletePaymentDialog(payment, provider),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToSupplierDetail(Supplier? supplier) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SupplierDetailScreen(supplier: supplier),
      ),
    );
  }

  void _showAddPaymentDialog(Supplier supplier, SupplierProvider provider) {
    final saleController = TextEditingController(text: supplier.dailySale.toString());
    final paidController = TextEditingController(text: supplier.dailyPaid.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update ${supplier.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: saleController,
              decoration: const InputDecoration(
                labelText: 'Today\'s Sale',
                prefixText: 'PKR ',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: paidController,
              decoration: const InputDecoration(
                labelText: 'Today\'s Paid',
                prefixText: 'PKR ',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final sale = double.tryParse(saleController.text) ?? 0.0;
              final paid = double.tryParse(paidController.text) ?? 0.0;
              try {
                await provider.updateDailySaleAndPaid(supplier.id, sale, paid);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Updated successfully')),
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
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(Supplier supplier, SupplierProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Supplier'),
        content: Text('Are you sure you want to delete ${supplier.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await provider.deleteSupplier(supplier.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Supplier deleted')),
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

  void _showDeletePaymentDialog(ScheduledPayment payment, ScheduledPaymentProvider provider) {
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

