import 'package:flutter/material.dart';
import 'package:drift/drift.dart' as drift;
import 'package:aadhira_erp/data/database.dart';

class AddCustomerPage extends StatefulWidget {
  final Customer? customer;

  const AddCustomerPage({super.key, this.customer});

  @override
  _AddCustomerPageState createState() => _AddCustomerPageState();
}

class _AddCustomerPageState extends State<AddCustomerPage> {
  final _formKey = GlobalKey<FormState>();
  late AppDatabase _db;
  late String _name;
  late String _phoneNumber;
  late String? _email;
  late String? _address;

  @override
  void initState() {
    super.initState();
    _db = AppDatabase();
    if (widget.customer != null) {
      _name = widget.customer!.name;
      _phoneNumber = widget.customer!.phoneNumber;
      _email = widget.customer!.email;
      _address = widget.customer!.address;
    } else {
      _name = '';
      _phoneNumber = '';
      _email = null;
      _address = null;
    }
  }

  @override
  void dispose() {
    _db.close();
    super.dispose();
  }

  Future<void> _saveCustomer() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      try {
        if (widget.customer == null) {
          // Check if phone number already exists
          final phoneExists = await _db.checkPhoneExists(_phoneNumber);
          if (phoneExists) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Phone number already exists')),
            );
            return;
          }

          final companion = CustomersCompanion(
            name: drift.Value(_name),
            phoneNumber: drift.Value(_phoneNumber),
            email: drift.Value(_email?.isEmpty ?? true ? null : _email),
            address: drift.Value(_address?.isEmpty ?? true ? null : _address),
          );
          await _db.insertCustomer(companion);
        } else {
          final updatedCustomer = Customer(
            id: widget.customer!.id,
            name: _name,
            phoneNumber: _phoneNumber,
            email: _email?.isEmpty ?? true ? null : _email,
            address: _address?.isEmpty ?? true ? null : _address,
          );
          await _db.updateCustomer(updatedCustomer, updatedCustomer.id as CustomersCompanion);
        }
        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error saving customer: $e')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.customer == null ? 'Add New Customer' : 'Edit Customer',
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(
                  labelText: 'Customer Name',
                  hintText: 'Example: Sajthan Eramapoorathy',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter Customer Name';
                  }
                  if (value.length < 1 || value.length > 50) {
                    return 'Name must be between 1 and 50 characters';
                  }
                  return null;
                },
                onSaved: (value) => _name = value!,
              ),
              TextFormField(
                initialValue: _phoneNumber,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: 'Example: +94 774 867 879',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter Phone Number';
                  }
                  if (value.length < 10 || value.length > 15) {
                    return 'Phone number must be between 10 and 15 characters';
                  }
                  return null;
                },
                onSaved: (value) => _phoneNumber = value!,
              ),
              TextFormField(
                initialValue: _email,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'Example: email@gmail.com',
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    if (value.length < 6 || value.length > 50) {
                      return 'Email must be between 6 and 50 characters';
                    }
                    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                      return 'Please enter a valid email';
                    }
                  }
                  return null;
                },
                onSaved: (value) => _email = value,
              ),
              TextFormField(
                initialValue: _address,
                decoration: const InputDecoration(
                  labelText: 'Address',
                  hintText: 'Example: No/5/15, Kanniya Road, Trincomalee',
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    if (value.length < 1 || value.length > 100) {
                      return 'Address must be between 1 and 100 characters';
                    }
                  }
                  return null;
                },
                onSaved: (value) => _address = value,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saveCustomer,
                child: Text(
                  widget.customer == null ? 'Add Customer' : 'Save Changes',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
