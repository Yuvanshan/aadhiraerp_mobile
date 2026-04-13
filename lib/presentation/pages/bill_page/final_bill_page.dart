import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/main_screen.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class FinalBillPage extends StatelessWidget {
  final String billNo;
  final String customerName;
  final double totalAmount;
  final int totalItems;
  final List<BillItemsCompanion> billItems;
  final String paymentMethod;
  final DateTime billDateTime;
  final double cashReceived;

  const FinalBillPage({
    super.key,
    required this.billNo,
    required this.customerName,
    required this.totalAmount,
    required this.totalItems,
    required this.billItems,
    required this.paymentMethod,
    required this.billDateTime,
    required this.cashReceived,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        final double balance = cashReceived - totalAmount;
        final DateFormat dateFormat = DateFormat(
          'EEE, MMM dd, yyyy - h:mm:ss a',
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Cashier'),
            actions: [
              IconButton(icon: const Icon(Icons.refresh), onPressed: () {}),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text(
                              'YMPV Stores',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Trincomalee Road, Vaharai\n076 400 0870',
                            ),
                            const SizedBox(height: 8),
                            Text(dateFormat.format(billDateTime)),
                            const Divider(),
                            _buildRow('Token Type', paymentMethod),
                            _buildRow('Customer Name', customerName),
                            _buildRow('Customer Type', 'R3'), // Placeholder
                            _buildRow(
                              'Address',
                              'Kallady, Batticaloa',
                            ), // Placeholder
                            const Divider(),
                            _buildRow('Description', 'Qty     Price'),
                            ...billItems.map(
                              (item) => _buildRow(
                                item.itemName.value,
                                '${item.quantity.value}        ${currencyProvider.formatCurrency(item.unitPrice.value)}',
                              ),
                            ),
                            const Divider(),
                            _buildRow(
                              'Sub Total',
                              currencyProvider.formatCurrency(totalAmount),
                            ),
                            _buildRow(
                              'Discount',
                              currencyProvider.formatCurrency(0.00),
                            ),
                            _buildRow(
                              'Grand Total',
                              currencyProvider.formatCurrency(totalAmount),
                            ),
                            _buildRow(
                              'Cash Received',
                              currencyProvider.formatCurrency(cashReceived),
                            ),
                            _buildRow(
                              'Balance',
                              currencyProvider.formatCurrency(balance),
                            ),
                            const Divider(),
                            const Text(
                              'Thank You! Visit again!',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Powered by Aadhira ERP',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Printing receipt...'),
                            ),
                          );
                        },
                        child: const Text(
                          'Print',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => MainScreen()),
                      );
                    },
                    child: const Text(
                      'New Sales',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 14)),
          Text(value, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}
