import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/transaction.dart';
import '../../models/supplier.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/supplier_provider.dart';
import 'transaction_detail_screen.dart';
import 'package:intl/intl.dart';

/// Screen showing all transactions for a specific supplier
class SupplierTransactionsScreen extends StatefulWidget {
  final Supplier supplier;

  const SupplierTransactionsScreen({super.key, required this.supplier});

  @override
  State<SupplierTransactionsScreen> createState() => _SupplierTransactionsScreenState();
}

class _SupplierTransactionsScreenState extends State<SupplierTransactionsScreen> {
  @override
  void initState() {
    super.initState();
    // Load transactions for this supplier
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadTransactionsForSupplier(widget.supplier.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final transactionProvider = context.watch<TransactionProvider>();
    
    final transactions = transactionProvider.transactions
        .where((t) => t.supplierId == widget.supplier.id)
        .toList();

    final totalSales = transactionProvider.getTotalSalesForSupplier(widget.supplier.id);
    final totalPayments = transactionProvider.getTotalPaymentsForSupplier(widget.supplier.id);

    return Scaffold(
      appBar: AppBar(
        title: Text('Transactions - ${widget.supplier.name}'),
      ),
      body: Column(
        children: [
          // Summary cards
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildSummaryCard(
                    context,
                    'Total Sales',
                    totalSales,
                    Colors.blue,
                    Icons.shopping_cart,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildSummaryCard(
                    context,
                    'Total Payments',
                    totalPayments,
                    Colors.green,
                    Icons.payment,
                  ),
                ),
              ],
            ),
          ),

          // Transactions list
          Expanded(
            child: transactionProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : transactions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No transactions yet',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          return _buildTransactionCard(context, transactions[index], transactionProvider);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TransactionDetailScreen(supplierId: widget.supplier.id),
            ),
          );
          // Reload transactions when returning
          if (mounted) {
            context.read<TransactionProvider>().loadTransactionsForSupplier(widget.supplier.id);
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryCard(BuildContext context, String label, double value, Color color, IconData icon) {
    return Card(
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              'PKR ${value.toStringAsFixed(2)}',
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

  Widget _buildTransactionCard(BuildContext context, Transaction transaction, TransactionProvider provider) {
    final isPayment = transaction.type == TransactionType.payment;
    final color = isPayment ? Colors.green : Colors.blue;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color,
          child: Icon(
            isPayment ? Icons.payment : Icons.shopping_cart,
            color: Colors.white,
          ),
        ),
        title: Text(
          isPayment ? 'Payment' : 'Sale',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              DateFormat('MMM dd, yyyy HH:mm').format(transaction.transactionDate),
            ),
            if (transaction.notes != null && transaction.notes!.isNotEmpty)
              Text(
                transaction.notes!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontStyle: FontStyle.italic,
                    ),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'PKR ${transaction.amount.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            if (transaction.receiptImagePath != null)
              const Icon(Icons.receipt, size: 16, color: Colors.grey),
          ],
        ),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TransactionDetailScreen(transaction: transaction),
            ),
          );
          // Reload transactions when returning
          if (mounted) {
            context.read<TransactionProvider>().loadTransactionsForSupplier(widget.supplier.id);
          }
        },
        onLongPress: () => _showDeleteDialog(transaction, provider),
      ),
    );
  }

  void _showDeleteDialog(Transaction transaction, TransactionProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: Text('Are you sure you want to delete this ${transaction.type == TransactionType.payment ? 'payment' : 'sale'} transaction?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await provider.deleteTransaction(transaction.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Transaction deleted')),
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

