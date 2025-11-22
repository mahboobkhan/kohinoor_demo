import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/supplier_provider.dart';
import 'transaction_detail_screen.dart';
import 'pdf_preview_screen.dart';
import 'package:intl/intl.dart';

/// Screen showing transactions grouped by date
class DailyTransactionsScreen extends StatefulWidget {
  const DailyTransactionsScreen({super.key});

  @override
  State<DailyTransactionsScreen> createState() => _DailyTransactionsScreenState();
}

class _DailyTransactionsScreenState extends State<DailyTransactionsScreen> {
  @override
  void initState() {
    super.initState();
    // Load all transactions
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TransactionProvider>().loadTransactions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final transactionProvider = context.watch<TransactionProvider>();
    final supplierProvider = context.read<SupplierProvider>();
    
    final dates = transactionProvider.getUniqueTransactionDates();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Transactions'),
        actions: [
          if (dates.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.print),
              tooltip: 'Print All Transactions',
              onPressed: () async {
                await _showPrintDialog(context, transactionProvider, supplierProvider);
              },
            ),
        ],
      ),
      body: transactionProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : dates.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 64, color: Colors.grey[400]),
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
                  itemCount: dates.length,
                  itemBuilder: (context, index) {
                    final date = dates[index];
                    final dayTransactions = transactionProvider.transactions
                        .where((t) {
                          final tDate = DateTime(t.transactionDate.year, t.transactionDate.month, t.transactionDate.day);
                          return tDate.isAtSameMomentAs(date);
                        })
                        .toList();

                    final totalSales = transactionProvider.getTotalSalesForDate(date);
                    final totalPayments = transactionProvider.getTotalPaymentsForDate(date);

                    return _buildDateCard(
                      context,
                      date,
                      dayTransactions,
                      totalSales,
                      totalPayments,
                      supplierProvider,
                      transactionProvider,
                    );
                  },
                ),
    );
  }

  Widget _buildDateCard(
    BuildContext context,
    DateTime date,
    List<Transaction> transactions,
    double totalSales,
    double totalPayments,
    SupplierProvider supplierProvider,
    TransactionProvider transactionProvider,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primary,
          child: Text(
            DateFormat('dd').format(date),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          DateFormat('MMMM dd, yyyy').format(date),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${transactions.length} transaction${transactions.length != 1 ? 's' : ''}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'Sales: PKR ${totalSales.toStringAsFixed(2)}',
              style: TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            Text(
              'Payments: PKR ${totalPayments.toStringAsFixed(2)}',
              style: TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
        children: [
          ...transactions.map((transaction) {
            final supplier = supplierProvider.getSupplierById(transaction.supplierId);
            return _buildTransactionTile(context, transaction, supplier?.name ?? 'Unknown', transactionProvider);
          }),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(
    BuildContext context,
    Transaction transaction,
    String supplierName,
    TransactionProvider provider,
  ) {
    final isPayment = transaction.type == TransactionType.payment;
    final color = isPayment ? Colors.green : Colors.blue;

    return ListTile(
      leading: Icon(
        isPayment ? Icons.payment : Icons.shopping_cart,
        color: color,
      ),
      title: Text(
        supplierName,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            DateFormat('HH:mm').format(transaction.transactionDate),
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
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'PKR ${transaction.amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          if (transaction.receiptImagePath != null)
            const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.receipt, size: 16, color: Colors.grey),
            ),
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
          context.read<TransactionProvider>().loadTransactions();
        }
      },
    );
  }

  Future<void> _showPrintDialog(
    BuildContext context,
    TransactionProvider transactionProvider,
    SupplierProvider supplierProvider,
  ) async {
    try {
      // Show date picker immediately without blocking
      final selectedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime.now().add(const Duration(days: 365)),
      );

      if (selectedDate == null || !context.mounted) {
        return;
      }

      // Generate PDF in background first
      final dayTransactions = transactionProvider.transactions
          .where((t) {
            final tDate = DateTime(t.transactionDate.year, t.transactionDate.month, t.transactionDate.day);
            return tDate.isAtSameMomentAs(DateTime(selectedDate.year, selectedDate.month, selectedDate.day));
          })
          .toList();

      if (dayTransactions.isEmpty) {
        if (context.mounted) {
          _showErrorDialog(
            context,
            'No Transactions Found',
            'No transactions found for the selected date:\n${DateFormat('MMMM dd, yyyy').format(selectedDate)}',
          );
        }
        return;
      }

      // Show progress dialog
      if (!context.mounted) return;
      
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  'Generating PDF Invoice...',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Date: ${DateFormat('MMMM dd, yyyy').format(selectedDate)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Text(
                  'Please wait...',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
              ],
            ),
          ),
        ),
      );

      // Generate PDF first (already showing progress dialog)
      Uint8List? pdfBytes;
      try {
        pdfBytes = await _generateDailyTransactionsPdf(selectedDate, dayTransactions, supplierProvider);
      } catch (e) {
        debugPrint('PDF generation error: $e');
        if (context.mounted) {
          Navigator.pop(context); // Close progress dialog
          _showErrorDialog(
            context,
            'PDF Generation Failed',
            'Failed to generate PDF invoice:\n\n$e\n\nPlease try again.',
          );
        }
        return;
      }

      // Close progress dialog
      if (context.mounted) {
        Navigator.pop(context);
      }

      if (pdfBytes == null || pdfBytes.isEmpty) {
        if (context.mounted) {
          _showErrorDialog(
            context,
            'PDF Generation Failed',
            'Failed to generate PDF invoice. The PDF is empty.\n\nPlease try again.',
          );
        }
        return;
      }

      // Small delay to ensure dialog is closed
      await Future.delayed(const Duration(milliseconds: 100));
      
      if (context.mounted) {
        // Navigate to preview screen with pre-generated PDF
        final finalPdfBytes = pdfBytes!; // Capture for closure
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PdfPreviewScreen(
              generatePdf: () async => finalPdfBytes,
              fileName: 'daily_transactions_${DateFormat('yyyy-MM-dd').format(selectedDate)}.pdf',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Print dialog error: $e');
      if (context.mounted) {
        // Try to close progress dialog if still open
        try {
          Navigator.pop(context);
        } catch (_) {
          // Dialog might already be closed
        }
        _showErrorDialog(
          context,
          'Error Generating PDF',
          'An error occurred while generating the PDF invoice:\n\n$e\n\nPlease try again.',
        );
      }
    }
  }

  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(child: Text(title)),
          ],
        ),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<Uint8List?> _generateDailyTransactionsPdf(
    DateTime date,
    List<Transaction> transactions,
    SupplierProvider supplierProvider,
  ) async {
    try {
      if (transactions.isEmpty) {
        return null;
      }
      
      final pdf = pw.Document();

      // Calculate totals
      final totalSales = transactions
          .where((t) => t.type == TransactionType.sale)
          .fold(0.0, (sum, t) => sum + t.amount);
      final totalPayments = transactions
          .where((t) => t.type == TransactionType.payment)
          .fold(0.0, (sum, t) => sum + t.amount);

      // Group transactions by supplier
      final transactionsBySupplier = <String, List<Transaction>>{};
      for (final transaction in transactions) {
        transactionsBySupplier.putIfAbsent(transaction.supplierId, () => []).add(transaction);
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(50),
          build: (pw.Context context) {
            return [
              // Beautiful Header with Invoice styling
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 20),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.blue700, width: 3),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'DAILY TRANSACTIONS INVOICE',
                          style: pw.TextStyle(
                            fontSize: 28,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue700,
                          ),
                        ),
                        pw.SizedBox(height: 8),
                        pw.Text(
                          'Date: ${DateFormat('MMMM dd, yyyy').format(date)}',
                          style: pw.TextStyle(
                            fontSize: 16,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Invoice #: ${DateFormat('yyyyMMdd').format(date)}',
                          style: pw.TextStyle(
                            fontSize: 14,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.all(12),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.blue50,
                            borderRadius: pw.BorderRadius.circular(8),
                            border: pw.Border.all(color: PdfColors.blue300, width: 1),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text(
                                'Generated',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.Text(
                                DateFormat('MMM dd, yyyy').format(DateTime.now()),
                                style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.Text(
                                DateFormat('HH:mm').format(DateTime.now()),
                                style: pw.TextStyle(
                                  fontSize: 11,
                                  color: PdfColors.grey600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),

              // Summary Cards
              pw.Row(
                children: [
                  // Total Transactions Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(16),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey100,
                        borderRadius: pw.BorderRadius.circular(10),
                        border: pw.Border.all(color: PdfColors.grey400, width: 1),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Text(
                            'Total Transactions',
                            style: pw.TextStyle(
                              fontSize: 12,
                              color: PdfColors.grey700,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            '${transactions.length}',
                            style: pw.TextStyle(
                              fontSize: 24,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.grey900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  // Total Sales Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(16),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.blue50,
                        borderRadius: pw.BorderRadius.circular(10),
                        border: pw.Border.all(color: PdfColors.blue300, width: 2),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Text(
                            'Total Sales',
                            style: pw.TextStyle(
                              fontSize: 12,
                              color: PdfColors.blue700,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            'PKR ${totalSales.toStringAsFixed(2)}',
                            style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  // Total Payments Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(16),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.green50,
                        borderRadius: pw.BorderRadius.circular(10),
                        border: pw.Border.all(color: PdfColors.green300, width: 2),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Text(
                            'Total Payments',
                            style: pw.TextStyle(
                              fontSize: 12,
                              color: PdfColors.green700,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            'PKR ${totalPayments.toStringAsFixed(2)}',
                            style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.green700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 35),

              // Section Header
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue700,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  'TRANSACTIONS BY SUPPLIER',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
              ),
              pw.SizedBox(height: 20),

              // Transactions grouped by supplier
              ...transactionsBySupplier.entries.map((entry) {
                final supplier = supplierProvider.getSupplierById(entry.key);
                final supplierTransactions = entry.value;
                final supplierSales = supplierTransactions
                    .where((t) => t.type == TransactionType.sale)
                    .fold(0.0, (sum, t) => sum + t.amount);
                final supplierPayments = supplierTransactions
                    .where((t) => t.type == TransactionType.payment)
                    .fold(0.0, (sum, t) => sum + t.amount);

                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 25),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300, width: 1.5),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Supplier Header
                      pw.Container(
                        padding: const pw.EdgeInsets.all(14),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey100,
                          borderRadius: const pw.BorderRadius.only(
                            topLeft: pw.Radius.circular(8),
                            topRight: pw.Radius.circular(8),
                          ),
                        ),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              supplier?.name ?? 'Unknown Supplier',
                              style: pw.TextStyle(
                                fontSize: 18,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey900,
                              ),
                            ),
                            pw.Row(
                              children: [
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.blue100,
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                  child: pw.Text(
                                    'Sales: PKR ${supplierSales.toStringAsFixed(2)}',
                                    style: pw.TextStyle(
                                      fontSize: 12,
                                      color: PdfColors.blue700,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                ),
                                pw.SizedBox(width: 8),
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: pw.BoxDecoration(
                                    color: PdfColors.green100,
                                    borderRadius: pw.BorderRadius.circular(4),
                                  ),
                                  child: pw.Text(
                                    'Payments: PKR ${supplierPayments.toStringAsFixed(2)}',
                                    style: pw.TextStyle(
                                      fontSize: 12,
                                      color: PdfColors.green700,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      pw.Divider(height: 1, color: PdfColors.grey300),
                      // Transactions Table
                      pw.Table(
                        border: pw.TableBorder(
                          verticalInside: pw.BorderSide(color: PdfColors.grey200, width: 0.5),
                        ),
                        children: [
                          // Table Header
                          pw.TableRow(
                            decoration: const pw.BoxDecoration(color: PdfColors.grey50),
                            children: [
                              _buildTableHeaderCell('Type'),
                              _buildTableHeaderCell('Time'),
                              _buildTableHeaderCell('Amount'),
                              _buildTableHeaderCell('Notes'),
                            ],
                          ),
                          // Transaction Rows
                          ...supplierTransactions.map((transaction) {
                            final isPayment = transaction.type == TransactionType.payment;
                            return pw.TableRow(
                              decoration: pw.BoxDecoration(
                                color: isPayment ? PdfColors.green50 : PdfColors.blue50,
                              ),
                              children: [
                                _buildTableCell(
                                  isPayment ? 'Payment' : 'Sale',
                                  isPayment ? PdfColors.green700 : PdfColors.blue700,
                                  isBold: true,
                                ),
                                _buildTableCell(
                                  DateFormat('HH:mm').format(transaction.transactionDate),
                                  PdfColors.grey700,
                                ),
                                _buildTableCell(
                                  'PKR ${transaction.amount.toStringAsFixed(2)}',
                                  isPayment ? PdfColors.green700 : PdfColors.blue700,
                                  isBold: true,
                                ),
                                _buildTableCell(
                                  transaction.notes?.isNotEmpty == true ? transaction.notes! : '-',
                                  PdfColors.grey600,
                                  isItalic: transaction.notes != null && transaction.notes!.isNotEmpty,
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                );
              }),

              // Footer
              pw.SizedBox(height: 30),
              pw.Divider(),
              pw.SizedBox(height: 15),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text(
                    'This is a computer-generated invoice',
                    style: pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey500,
                      fontStyle: pw.FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      if (bytes.isEmpty) {
        debugPrint('Error: Generated PDF is empty');
        return null;
      }
      debugPrint('PDF generated successfully: ${bytes.length} bytes');
      return bytes;
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      return null;
    }
  }

  pw.Widget _buildTableHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(10),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.grey800,
        ),
      ),
    );
  }

  pw.Widget _buildTableCell(String text, PdfColor color, {bool isBold = false, bool isItalic = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(10),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          fontStyle: isItalic ? pw.FontStyle.italic : pw.FontStyle.normal,
          color: color,
        ),
      ),
    );
  }
}

