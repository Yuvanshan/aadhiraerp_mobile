import 'package:flutter/material.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:provider/provider.dart';

class BillPage extends StatelessWidget {
  const BillPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return Scaffold(
          backgroundColor: Colors.grey[200],
          appBar: AppBar(title: const Text('Receipt'), centerTitle: true),
          body: Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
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
                    const Text('Trincomalee Road, Vaharai\n076 400 0870'),
                    const SizedBox(height: 4),
                    const Text('Mon, Feb 10, 2025 - 9:27:53 AM'),
                    const Divider(),
                    _buildRow('Token Type:', 'Cash'),
                    _buildRow('Customer Name:', 'Sajithan E'),
                    _buildRow('Customer Type:', 'R3'),
                    _buildRow('Address:', 'Kallady, Batticaloa'),
                    const Divider(),
                    _buildRow('Description', 'Qty     Price'),
                    _buildRow(
                      'Anchor 400g',
                      '1        ${currencyProvider.formatCurrency(1050.00)}',
                    ),
                    _buildRow(
                      'Viva 400g',
                      '1        ${currencyProvider.formatCurrency(950.00)}',
                    ),
                    _buildRow(
                      'Lifebuoy 100g',
                      '1        ${currencyProvider.formatCurrency(190.00)}',
                    ),
                    _buildRow(
                      'Lemon Puff',
                      '1        ${currencyProvider.formatCurrency(330.00)}',
                    ),
                    const Divider(),
                    _buildRow(
                      'Sub Total',
                      currencyProvider.formatCurrency(2560.00),
                    ),
                    _buildRow(
                      'Discount',
                      currencyProvider.formatCurrency(0.00),
                    ),
                    _buildRow(
                      'Grand Total',
                      currencyProvider.formatCurrency(2560.00),
                    ),
                    _buildRow(
                      'Cash Received',
                      currencyProvider.formatCurrency(3000.00),
                    ),
                    _buildRow(
                      'Balance',
                      currencyProvider.formatCurrency(440.00),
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
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.cancel),
                        label: const Text('Cancel'),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon: const Icon(Icons.print),
                        label: const Text('Print'),
                        onPressed: () {
                          debugPrint("Printing receipt...");
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {
                    debugPrint("New sales started.");
                  },
                  child: const Text(
                    'New Sales',
                    style: TextStyle(color: Colors.white),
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
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
