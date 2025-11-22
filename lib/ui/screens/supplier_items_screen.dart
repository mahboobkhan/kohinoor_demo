import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/supplier_item.dart';
import '../../providers/supplier_item_provider.dart';
import '../../providers/supplier_provider.dart';
import 'package:intl/intl.dart';

/// Screen for managing supplier items
class SupplierItemsScreen extends StatefulWidget {
  final String supplierId;

  const SupplierItemsScreen({super.key, required this.supplierId});

  @override
  State<SupplierItemsScreen> createState() => _SupplierItemsScreenState();
}

class _SupplierItemsScreenState extends State<SupplierItemsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SupplierItemProvider>().loadItemsForSupplier(widget.supplierId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final itemProvider = context.watch<SupplierItemProvider>();
    final supplierProvider = context.read<SupplierProvider>();
    final supplier = supplierProvider.getSupplierById(widget.supplierId);
    final items = itemProvider.getItemsForSupplier(widget.supplierId);
    final totalValue = itemProvider.getTotalValueForSupplier(widget.supplierId);

    return Scaffold(
      appBar: AppBar(
        title: Text('Items - ${supplier?.name ?? "Supplier"}'),
      ),
      body: Column(
        children: [
          // Total value card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  'Total Items Value',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  NumberFormat.currency(symbol: 'PKR ', decimalDigits: 2).format(totalValue),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),

          // Items list
          Expanded(
            child: itemProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No items yet',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          return _buildItemCard(items[index], itemProvider);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddItemDialog(null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildItemCard(SupplierItem item, SupplierItemProvider provider) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: ListTile(
        title: Text(
          item.itemName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('Unit Price: PKR ${item.unitPrice.toStringAsFixed(2)}'),
            Text('Quantity: ${item.quantity}'),
            Text(
              'Total: PKR ${item.totalValue.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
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
              onPressed: () => _showAddItemDialog(item),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              tooltip: 'Delete',
              onPressed: () => _showDeleteDialog(item, provider),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddItemDialog(SupplierItem? item) {
    final nameController = TextEditingController(text: item?.itemName ?? '');
    final priceController = TextEditingController(text: item?.unitPrice.toString() ?? '0');
    final quantityController = TextEditingController(text: item?.quantity.toString() ?? '1');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item == null ? 'Add Item' : 'Edit Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Item Name *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: priceController,
              decoration: const InputDecoration(
                labelText: 'Unit Price *',
                border: OutlineInputBorder(),
                prefixText: 'PKR ',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: quantityController,
              decoration: const InputDecoration(
                labelText: 'Quantity *',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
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
              final name = nameController.text.trim();
              final price = double.tryParse(priceController.text);
              final quantity = int.tryParse(quantityController.text);

              if (name.isEmpty || price == null || quantity == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please fill all fields')),
                );
                return;
              }

              try {
                final provider = context.read<SupplierItemProvider>();
                final newItem = item?.copyWith(
                      itemName: name,
                      unitPrice: price,
                      quantity: quantity,
                    ) ??
                    SupplierItem(
                      id: const Uuid().v4(),
                      supplierId: widget.supplierId,
                      itemName: name,
                      unitPrice: price,
                      quantity: quantity,
                    );

                if (item == null) {
                  await provider.addSupplierItem(newItem);
                } else {
                  await provider.updateSupplierItem(newItem);
                }

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(item == null ? 'Item added' : 'Item updated'),
                    ),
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
            child: Text(item == null ? 'Add' : 'Update'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(SupplierItem item, SupplierItemProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Are you sure you want to delete ${item.itemName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await provider.deleteSupplierItem(item.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Item deleted')),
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

