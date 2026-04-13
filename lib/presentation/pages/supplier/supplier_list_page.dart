import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:drift/drift.dart' as drift;

// Supplier model (matches the database schema)
class Supplier {
  final int id;
  final String name;
  final String phoneNumber;
  final String? address;

  Supplier({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.address,
  });
}

// Supplier provider
class SupplierProvider extends ChangeNotifier {
  final AppDatabase _db;
  List<Supplier> _suppliers = [];

  List<Supplier> get suppliers => _suppliers;

  SupplierProvider(this._db) {
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    try {
      final supplierList = await _db.getAllSuppliers();
      _suppliers = supplierList
          .map(
            (s) => Supplier(
              id: s.id,
              name: s.name,
              phoneNumber: s.phoneNumber,
              address: s.address,
            ),
          )
          .toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading suppliers: $e');
    }
  }

  Future<void> addSupplier(
    String name,
    String phoneNumber,
    String? address,
  ) async {
    try {
      await _db.insertSupplier(
        SuppliersCompanion(
          name: drift.Value(name),
          phoneNumber: drift.Value(phoneNumber),
          address: drift.Value(address),
        ),
      );
      await _loadSuppliers();
    } catch (e) {
      debugPrint('Error adding supplier: $e');
      throw Exception('Failed to add supplier: $e');
    }
  }

  Future<void> removeSupplier(int id) async {
    try {
      await _db.deleteSupplier(id);
      await _loadSuppliers();
    } catch (e) {
      debugPrint('Error removing supplier: $e');
      throw Exception('Failed to remove supplier: $e');
    }
  }
}

// Supplier Page
class SupplierPage extends StatelessWidget {
  const SupplierPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Provide the SupplierProvider at a higher level or ensure AppDatabase is available
    final database = Provider.of<AppDatabase>(context, listen: false);
    return ChangeNotifierProvider(
      create: (_) => SupplierProvider(database),
      child: Builder(
        builder: (BuildContext context) {
          return Scaffold(
            appBar: AppBar(title: const Text("Supplier Management")),
            body: const SupplierList(),
            floatingActionButton: FloatingActionButton(
              onPressed: () {
                final supplierProvider = Provider.of<SupplierProvider>(
                  context,
                  listen: false,
                );
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ChangeNotifierProvider.value(
                    value: supplierProvider,
                    child: const AddSupplierForm(),
                  ),
                );
              },
              child: const Icon(Icons.add),
            ),
          );
        },
      ),
    );
  }
}

// Supplier list UI
class SupplierList extends StatelessWidget {
  const SupplierList({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SupplierProvider>(
      builder: (context, provider, _) {
        final suppliers = provider.suppliers;

        if (suppliers.isEmpty) {
          return const Center(child: Text("No suppliers added."));
        }

        return ListView.builder(
          itemCount: suppliers.length,
          itemBuilder: (context, index) {
            final supplier = suppliers[index];
            return ListTile(
              title: Text(supplier.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Phone: ${supplier.phoneNumber}"),
                  Text("Address: ${supplier.address ?? 'Not provided'}"),
                ],
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  try {
                    await provider.removeSupplier(supplier.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${supplier.name} deleted')),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Failed to delete supplier: $e')),
                    );
                  }
                },
              ),
            );
          },
        );
      },
    );
  }
}

// Add supplier form
class AddSupplierForm extends StatefulWidget {
  const AddSupplierForm({super.key});

  @override
  State<AddSupplierForm> createState() => _AddSupplierFormState();
}

class _AddSupplierFormState extends State<AddSupplierForm> {
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _phoneNumber = '';
  String _address = '';

  void _saveForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();

      try {
        await Provider.of<SupplierProvider>(
          context,
          listen: false,
        ).addSupplier(_name, _phoneNumber, _address.isEmpty ? null : _address);

        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Supplier $_name added')));
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Failed to add supplier: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Wrap(
          children: [
            const Text("Add New Supplier", style: TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    decoration: const InputDecoration(labelText: "Name"),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Enter a name";
                      }
                      if (value.length < 1 || value.length > 50) {
                        return "Name must be between 1 and 50 characters";
                      }
                      return null;
                    },
                    onSaved: (value) => _name = value!,
                  ),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: "Phone Number",
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Enter a phone number";
                      }
                      if (value.length < 10 || value.length > 15) {
                        return "Phone number must be between 10 and 15 characters";
                      }
                      return null;
                    },
                    onSaved: (value) => _phoneNumber = value!,
                    keyboardType: TextInputType.phone,
                  ),
                  TextFormField(
                    decoration: const InputDecoration(
                      labelText: "Address (Optional)",
                    ),
                    validator: (value) {
                      if (value != null &&
                          value.isNotEmpty &&
                          (value.length < 1 || value.length > 100)) {
                        return "Address must be between 1 and 100 characters";
                      }
                      return null;
                    },
                    onSaved: (value) => _address = value ?? '',
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _saveForm,
                    child: const Text("Add Supplier"),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
