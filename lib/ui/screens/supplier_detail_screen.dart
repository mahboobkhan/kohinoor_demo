import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/supplier.dart';
import '../../providers/supplier_provider.dart';
import 'supplier_items_screen.dart';
import 'scheduled_payment_detail_screen.dart';
import 'supplier_transactions_screen.dart';
import 'package:intl/intl.dart';

/// Screen for creating or editing a supplier
class SupplierDetailScreen extends StatefulWidget {
  final Supplier? supplier;

  const SupplierDetailScreen({super.key, this.supplier});

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _dailySaleController;
  late TextEditingController _dailyPaidController;
  String? _receiptImagePath;
  final ImagePicker _imagePicker = ImagePicker();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.supplier?.name ?? '');
    _dailySaleController = TextEditingController(
      text: widget.supplier?.dailySale.toString() ?? '0',
    );
    _dailyPaidController = TextEditingController(
      text: widget.supplier?.dailyPaid.toString() ?? '0',
    );
    _receiptImagePath = widget.supplier?.receiptImagePath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _dailySaleController.dispose();
    _dailyPaidController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        if (kIsWeb) {
          // For web, store the path directly (it's a data URL or file path)
          setState(() {
            _receiptImagePath = image.path;
          });
        } else {
          // For mobile, save to app directory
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

  Future<void> _saveSupplier() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final provider = context.read<SupplierProvider>();
      final now = DateTime.now();

      final supplier = widget.supplier?.copyWith(
            name: _nameController.text.trim(),
            dailySale: double.tryParse(_dailySaleController.text) ?? widget.supplier!.dailySale,
            dailyPaid: double.tryParse(_dailyPaidController.text) ?? widget.supplier!.dailyPaid,
            receiptImagePath: _receiptImagePath,
            lastUpdatedDate: now,
          ) ??
          Supplier(
            id: const Uuid().v4(),
            name: _nameController.text.trim(),
            createdDate: now,
            lastUpdatedDate: now,
            dailySale: 0.0,
            dailyPaid: 0.0,
            receiptImagePath: null,
          );

      if (widget.supplier == null) {
        await provider.addSupplier(supplier);
      } else {
        await provider.updateSupplier(supplier);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.supplier == null
                ? 'Supplier created successfully'
                : 'Supplier updated successfully'),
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
    final isEditing = widget.supplier != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Supplier' : 'New Supplier'),
        actions: [
          if (isEditing) ...[
            IconButton(
              icon: const Icon(Icons.receipt_long),
              tooltip: 'View Transactions',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SupplierTransactionsScreen(supplier: widget.supplier!),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.schedule),
              tooltip: 'Schedule Payment',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ScheduledPaymentDetailScreen(
                      supplierId: widget.supplier!.id,
                    ),
                  ),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.inventory_2),
              tooltip: 'View Items',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SupplierItemsScreen(supplierId: widget.supplier!.id),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Non-editable fields (if editing)
            if (isEditing) ...[
              _buildReadOnlyField('Supplier ID', widget.supplier!.id),
              const SizedBox(height: 16),
              _buildReadOnlyField(
                'Created Date',
                DateFormat('MMM dd, yyyy HH:mm').format(widget.supplier!.createdDate),
              ),
              const SizedBox(height: 16),
              _buildReadOnlyField(
                'Last Updated',
                DateFormat('MMM dd, yyyy HH:mm').format(widget.supplier!.lastUpdatedDate),
              ),
              const SizedBox(height: 16),
              _buildReadOnlyField(
                'Total Sale',
                'PKR ${widget.supplier!.totalSale.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 16),
              _buildReadOnlyField(
                'Total Paid',
                'PKR ${widget.supplier!.totalPaid.toStringAsFixed(2)}',
              ),
              const Divider(height: 32),
            ],

            // Editable fields
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Supplier Name *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter supplier name';
                }
                return null;
              },
            ),
            // Only show daily sale/paid and receipt when editing
            if (isEditing) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _dailySaleController,
                decoration: const InputDecoration(
                  labelText: 'Daily Sale',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.shopping_cart),
                  prefixText: 'PKR ',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _dailyPaidController,
                decoration: const InputDecoration(
                  labelText: 'Daily Paid',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.payment),
                  prefixText: 'PKR ',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
            ],
            const SizedBox(height: 32),

            // Save button
            ElevatedButton(
              onPressed: _isSaving ? null : _saveSupplier,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEditing ? 'Update Supplier' : 'Create Supplier'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadOnlyField(String label, String value) {
    return TextFormField(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.grey[200],
      ),
      readOnly: true,
      enabled: false,
    );
  }
}

