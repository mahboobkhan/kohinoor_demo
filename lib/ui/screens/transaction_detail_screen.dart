import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/transaction.dart';
import '../../models/supplier.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/supplier_provider.dart';
import 'package:intl/intl.dart';

/// Screen for creating or editing a transaction
class TransactionDetailScreen extends StatefulWidget {
  final Transaction? transaction;
  final String? supplierId;

  const TransactionDetailScreen({
    super.key,
    this.transaction,
    this.supplierId,
  });

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late TextEditingController _notesController;
  String? _selectedSupplierId;
  DateTime _selectedDate = DateTime.now();
  TransactionType _selectedType = TransactionType.payment;
  String? _receiptImagePath;
  final ImagePicker _imagePicker = ImagePicker();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedSupplierId = widget.transaction?.supplierId ?? widget.supplierId;
    _selectedDate = widget.transaction?.transactionDate ?? DateTime.now();
    _selectedType = widget.transaction?.type ?? TransactionType.payment;
    _amountController = TextEditingController(
      text: widget.transaction?.amount.toString() ?? '0',
    );
    _notesController = TextEditingController(
      text: widget.transaction?.notes ?? '',
    );
    _receiptImagePath = widget.transaction?.receiptImagePath;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        if (kIsWeb) {
          setState(() {
            _receiptImagePath = image.path;
          });
        } else {
          final appDir = await getApplicationDocumentsDirectory();
          final fileName = '${const Uuid().v4()}.jpg';
          final savedImage = await File(image.path).copy('${appDir.path}/$fileName');
          setState(() {
            _receiptImagePath = savedImage.path;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDate),
      );
      if (time != null) {
        setState(() {
          _selectedDate = DateTime(
            picked.year,
            picked.month,
            picked.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSupplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a supplier')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final provider = context.read<TransactionProvider>();
      final amount = double.tryParse(_amountController.text) ?? 0.0;

      if (amount <= 0) {
        throw Exception('Amount must be greater than 0');
      }

      final transaction = widget.transaction?.copyWith(
            supplierId: _selectedSupplierId!,
            transactionDate: _selectedDate,
            amount: amount,
            type: _selectedType,
            receiptImagePath: _receiptImagePath,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          ) ??
          Transaction(
            id: const Uuid().v4(),
            supplierId: _selectedSupplierId!,
            transactionDate: _selectedDate,
            amount: amount,
            type: _selectedType,
            receiptImagePath: _receiptImagePath,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
            createdDate: DateTime.now(),
          );

      if (widget.transaction == null) {
        await provider.addTransaction(transaction);
      } else {
        await provider.updateTransaction(transaction);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.transaction == null
                ? 'Transaction created successfully'
                : 'Transaction updated successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final supplierProvider = context.watch<SupplierProvider>();
    final suppliers = supplierProvider.suppliers;
    final isEditing = widget.transaction != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Transaction' : 'New Transaction'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Transaction type
            Text(
              'Transaction Type',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SegmentedButton<TransactionType>(
              segments: const [
                ButtonSegment(
                  value: TransactionType.payment,
                  label: Text('Payment'),
                  icon: Icon(Icons.payment),
                ),
                ButtonSegment(
                  value: TransactionType.sale,
                  label: Text('Sale'),
                  icon: Icon(Icons.shopping_cart),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (Set<TransactionType> newSelection) {
                setState(() {
                  _selectedType = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 24),

            // Supplier dropdown
            DropdownButtonFormField<String>(
              value: _selectedSupplierId,
              decoration: const InputDecoration(
                labelText: 'Supplier *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
              items: suppliers.map((supplier) {
                return DropdownMenuItem(
                  value: supplier.id,
                  child: Text(supplier.name),
                );
              }).toList(),
              onChanged: widget.supplierId != null
                  ? null
                  : (value) {
                      setState(() {
                        _selectedSupplierId = value;
                      });
                    },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select a supplier';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Date picker
            InkWell(
              onTap: _selectDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Transaction Date & Time *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  DateFormat('MMM dd, yyyy HH:mm').format(_selectedDate),
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Amount
            TextFormField(
              controller: _amountController,
              decoration: const InputDecoration(
                labelText: 'Amount *',
                border: OutlineInputBorder(),
                prefixIcon: const Icon(Icons.attach_money),
                prefixText: 'PKR ',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter amount';
                }
                final amount = double.tryParse(value);
                if (amount == null || amount <= 0) {
                  return 'Amount must be greater than 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (Optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.note),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            // Receipt image section
            Text(
              'Receipt Image',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_receiptImagePath != null) ...[
              kIsWeb
                  ? Image.network(
                      _receiptImagePath!,
                      height: 200,
                      fit: BoxFit.contain,
                    )
                  : Image.file(
                      File(_receiptImagePath!),
                      height: 200,
                      fit: BoxFit.contain,
                    ),
              const SizedBox(height: 8),
            ],
            ElevatedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.upload_file),
              label: Text(_receiptImagePath == null ? 'Upload Receipt' : 'Change Receipt'),
            ),
            const SizedBox(height: 32),

            // Save button
            ElevatedButton(
              onPressed: _isSaving ? null : _saveTransaction,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEditing ? 'Update Transaction' : 'Create Transaction'),
            ),
          ],
        ),
      ),
    );
  }
}

