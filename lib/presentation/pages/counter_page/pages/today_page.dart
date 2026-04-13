import 'package:flutter/material.dart';
import 'package:drift/drift.dart' as drift;
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:provider/provider.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({super.key});

  @override
  TodayPageState createState() => TodayPageState();
}

class TodayPageState extends State<TodayPage> {
  final db = AppDatabase();
  late Future<List<Bill>> _billsFuture;
  String _filterType = 'All';

  @override
  void initState() {
    super.initState();
    _loadBills();
  }

  void _loadBills() {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final query = db.select(db.bills)
      ..where((tbl) => tbl.billDateTime.isBetweenValues(startOfDay, endOfDay));

    if (_filterType != 'All') {
      query.where((tbl) => tbl.paidBy.equals(_filterType));
    }

    setState(() {
      _billsFuture = query.get();
    });
  }

  void _showFilterDialog() {
    String selectedFilter = _filterType;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Bills'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: ['All', 'Cash', 'Card'].map((filter) {
              return RadioListTile<String>(
                title: Text(filter),
                value: filter,
                groupValue: selectedFilter,
                onChanged: (value) {
                  setState(() {
                    selectedFilter = value!;
                  });
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text('Apply'),
              onPressed: () {
                Navigator.of(context).pop();
                setState(() {
                  _filterType = selectedFilter;
                });
                _loadBills();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Today Page'),
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: _showFilterDialog,
              ),
            ],
          ),
          body: FutureBuilder<List<Bill>>(
            future: _billsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('No bills for today'));
              } else {
                final bills = snapshot.data!;
                return ListView.builder(
                  itemCount: bills.length,
                  itemBuilder: (context, index) {
                    final bill = bills[index];
                    return Card(
                      margin: const EdgeInsets.all(8.0),
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long),
                        title: Text('Bill No: ${bill.billNo}'),
                        subtitle: Text(
                          '${bill.paidBy} by ${bill.userName}\nItems: ${bill.totalItems} • ${bill.billDateTime.toLocal()}',
                        ),
                        trailing: Text(
                          currencyProvider.formatCurrency(bill.amount),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => BillDetailsPage(bill: bill),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              }
            },
          ),
        );
      },
    );
  }
}

class BillDetailsPage extends StatelessWidget {
  final Bill bill;

  const BillDetailsPage({super.key, required this.bill});

  Future<List<BillItem>> _fetchBillItems(AppDatabase db) {
    return db.getBillItemsByBillNo(bill.billNo);
  }

  @override
  Widget build(BuildContext context) {
    final db = AppDatabase();
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Bill Details - ${bill.billNo}'),
            automaticallyImplyLeading: false,
          ),
          body: FutureBuilder<List<BillItem>>(
            future: _fetchBillItems(db),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final items = snapshot.data ?? [];

              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: ListView(
                  children: [
                    Text(
                      'Bill No: ${bill.billNo}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Date: ${bill.billDateTime.toLocal().toString().split('.')[0]}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Time: ${TimeOfDay.fromDateTime(bill.billDateTime).format(context)}',
                    ),
                    const SizedBox(height: 4),
                    Text('User: ${bill.userName}'),
                    const SizedBox(height: 4),
                    Text('Payment Method: ${bill.paidBy}'),
                    const Divider(height: 24),
                    const Text(
                      'Items Billed:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (items.isEmpty)
                      const Text(
                        'No items found.',
                        style: TextStyle(color: Colors.grey),
                      )
                    else
                      ...items.map(
                        (item) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(item.itemName),
                          subtitle: Text(
                            'Qty: ${item.quantity} × ${currencyProvider.formatCurrency(item.unitPrice)}',
                          ),
                          trailing: Text(
                            currencyProvider.formatCurrency(
                              item.unitPrice * item.quantity,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total Amount:',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          currencyProvider.formatCurrency(bill.amount),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    Center(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Back'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
