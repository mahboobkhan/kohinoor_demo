import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/scheduled_payment.dart';
import '../../providers/scheduled_payment_provider.dart';
import '../../providers/supplier_provider.dart';

/// Screen for creating or editing a scheduled payment
class ScheduledPaymentDetailScreen extends StatefulWidget {
  final ScheduledPayment? payment;
  final String? supplierId;

  const ScheduledPaymentDetailScreen({
    super.key,
    this.payment,
    this.supplierId,
  });

  @override
  State<ScheduledPaymentDetailScreen> createState() => _ScheduledPaymentDetailScreenState();
}

class _ScheduledPaymentDetailScreenState extends State<ScheduledPaymentDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  String? _selectedSupplierId;
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedSupplierId = widget.payment?.supplierId ?? widget.supplierId;
    _selectedDate = widget.payment?.scheduledDate ?? DateTime.now();
    _amountController = TextEditingController(
      text: widget.payment?.amount.toString() ?? '0',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _savePayment() async {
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
      final provider = context.read<ScheduledPaymentProvider>();
      final amount = double.tryParse(_amountController.text) ?? 0.0;

      if (amount <= 0) {
        throw Exception('Amount must be greater than 0');
      }

      final payment = widget.payment?.copyWith(
            supplierId: _selectedSupplierId!,
            scheduledDate: _selectedDate,
            amount: amount,
          ) ??
          ScheduledPayment(
            id: const Uuid().v4(),
            supplierId: _selectedSupplierId!,
            scheduledDate: _selectedDate,
            amount: amount,
            isCompleted: false,
          );

      if (widget.payment == null) {
        await provider.addScheduledPayment(payment);
      } else {
        await provider.updateScheduledPayment(payment);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.payment == null
                ? 'Scheduled payment created'
                : 'Scheduled payment updated'),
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
    final isEditing = widget.payment != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Scheduled Payment' : 'New Scheduled Payment'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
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
              onChanged: (value) {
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
                  labelText: 'Scheduled Date *',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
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
            const SizedBox(height: 32),

            // Save button
            ElevatedButton(
              onPressed: _isSaving ? null : _savePayment,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEditing ? 'Update Payment' : 'Create Payment'),
            ),
          ],
        ),
      ),
    );
  }
}

