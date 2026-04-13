import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/presentation/pages/customers/add_customer.dart';

class CustomerDetailPage extends StatefulWidget {
  const CustomerDetailPage({super.key});

  @override
  _CustomerDetailPageState createState() => _CustomerDetailPageState();
}

class _CustomerDetailPageState extends State<CustomerDetailPage> {
  late AppDatabase _db;
  List<Customer> _customers = [];
  List<Customer> _filteredCustomers = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _db = AppDatabase();
    _loadCustomers();
    _searchController.addListener(_filterCustomers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _db.close();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    try {
      final customers = await _db.getAllCustomers();
      if (mounted) {
        setState(() {
          _customers = customers;
          _filteredCustomers = customers;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading customers: $e')));
      }
    }
  }

  void _filterCustomers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredCustomers = _customers.where((customer) {
        return customer.name.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _showCustomerPopup(Customer customer) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(customer.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ID: ${customer.id}'),
            Text('Phone: ${customer.phoneNumber}'),
            Text('Email: ${customer.email ?? 'N/A'}'),
            Text('Address: ${customer.address ?? 'N/A'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => _editCustomer(customer),
            child: const Icon(Icons.edit),
          ),
          TextButton(
            onPressed: () => _deleteCustomer(customer.id),
            child: const Icon(Icons.delete),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _editCustomer(Customer customer) {
    Navigator.pop(context); // Close the popup
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddCustomerPage(customer: customer),
      ),
    ).then((_) => _loadCustomers());
  }

  Future<void> _deleteCustomer(int id) async {
    try {
      await _db.deleteCustomer(id);
      if (mounted) {
        Navigator.pop(context);
        _loadCustomers();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting customer: $e')));
      }
    }
  }

  void _navigateToAddCustomer() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddCustomerPage()),
    ).then((_) => _loadCustomers());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Customers Details')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search Customer Name Here...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredCustomers.length,
              itemBuilder: (context, index) {
                final customer = _filteredCustomers[index];
                return ListTile(
                  title: Text(customer.name),
                  onTap: () => _showCustomerPopup(customer),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton(
              onPressed: _navigateToAddCustomer,
              child: const Text('Add New Customer'),
            ),
          ),
        ],
      ),
    );
  }
}
