import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart' as db;
import 'package:aadhira_erp/data/database.dart' hide CartItem; // Ensure BillItemsCompanion is imported
import 'package:aadhira_erp/models/cart_item.dart';
import 'package:aadhira_erp/presentation/pages/bill_page/final_bill_page.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:provider/provider.dart';

class CashPaymentPage extends StatefulWidget {
  final String billNo;
  final String customerName;
  final double totalAmount;
  final int totalItems;
  final List<BillItemsCompanion> billItems;
  final String paymentMethod;
  final DateTime billDateTime;
  final List<CartItem> cartItems; // Added to validate stock

  const CashPaymentPage({
    super.key,
    required this.billNo,
    required this.customerName,
    required this.totalAmount,
    required this.totalItems,
    required this.billItems,
    required this.paymentMethod,
    required this.billDateTime,
    required this.cartItems,
  });

  @override
  _CashPaymentPageState createState() => _CashPaymentPageState();
}

class _CashPaymentPageState extends State<CashPaymentPage> {
  final TextEditingController _cashController = TextEditingController();
  double _change = 0.0;
  final AppDatabase db = AppDatabase();

  @override
  void initState() {
    super.initState();
    print('Total Amount received: ${widget.totalAmount}');
    print('Cart items received: ${widget.cartItems.length}');
  }

  @override
  void dispose() {
    _cashController.dispose();
    super.dispose();
  }

  void _calculateChange(String value) {
    final cashReceived = double.tryParse(value) ?? 0.0;
    setState(() {
      _change = cashReceived - widget.totalAmount;
    });
  }

  void _showAddNoteDialog() {
    final TextEditingController noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add Note"),
        content: TextField(
          controller: noteController,
          decoration: const InputDecoration(hintText: "Enter note"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Note added: ${noteController.text}")),
              );
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<bool> _validateStock() async {
    for (var item in widget.cartItems) {
      final product = await (db.select(db.products)
            ..where((tbl) => tbl.id.equals(item.product.id)))
          .getSingleOrNull();
      if (product == null || product.totalQty < item.quantity) {
        return false;
      }
    }
    return true;
  }

  void _showSuccessAndBill() async {
    if (_cashController.text.isEmpty ||
        double.tryParse(_cashController.text) == null ||
        double.parse(_cashController.text) < widget.totalAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Please enter a valid amount greater than or equal to the total",
          ),
        ),
      );
      return;
    }

    // Validate stock before proceeding
    final isStockValid = await _validateStock();
    if (!isStockValid) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient stock for some items')),
      );
      return;
    }

    // Save the bill as a completed sale
    try {
      final bill = BillsCompanion(
        billNo: drift.Value(widget.billNo),
        userName: const drift.Value('Cashier'),
        amount: drift.Value(widget.totalAmount),
        totalItems: drift.Value(widget.totalItems),
        paidBy: drift.Value(widget.paymentMethod),
        billDateTime: drift.Value(widget.billDateTime),
        status: const drift.Value('completed'),
      );

      // Insert bill and bill items, and update stock
      final billId = await db.insertBill(bill, widget.billItems);
      print('Bill saved with ID: $billId, status: completed');

      // Clear the cart after successful bill creation
      await db.clearCart();
      print('Cart cleared after sale');

      if (!mounted) return;

      // Show success dialog
      showDialog(
        context: context,
        builder: (context) {
          final currencyCode = Provider.of<CurrencyProvider>(context).currencyCode;
          return AlertDialog(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle_outline, color: Colors.orange, size: 60),
                const SizedBox(height: 20),
                const Text(
                  'Successful !',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'NOTE: Don\'t forget to smile at customers.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Text(
                  'Method of Payment: ${widget.paymentMethod}',
                  style: const TextStyle(fontSize: 16),
                ),
                Text(
                  'Total Amount: ${currencyCode.isEmpty ? 'Rs.' : currencyCode} ${widget.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 20),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FinalBillPage(
                          billNo: widget.billNo,
                          customerName: widget.customerName,
                          totalAmount: widget.totalAmount,
                          totalItems: widget.totalItems,
                          billItems: widget.billItems,
                          paymentMethod: widget.paymentMethod,
                          billDateTime: widget.billDateTime,
                          cashReceived: double.parse(_cashController.text),
                        ),
                      ),
                    );
                  },
                  child: const Text('SEND RECEIPT'),
                ),
              ],
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FinalBillPage(
                        billNo: widget.billNo,
                        customerName: widget.customerName,
                        totalAmount: widget.totalAmount,
                        totalItems: widget.totalItems,
                        billItems: widget.billItems,
                        paymentMethod: widget.paymentMethod,
                        billDateTime: widget.billDateTime,
                        cashReceived: double.parse(_cashController.text),
                      ),
                    ),
                  );
                },
                child: const Text('Print the Receipt'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Sent Receipt on WhatsApp')),
                  );
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FinalBillPage(
                        billNo: widget.billNo,
                        customerName: widget.customerName,
                        totalAmount: widget.totalAmount,
                        totalItems: widget.totalItems,
                        billItems: widget.billItems,
                        paymentMethod: widget.paymentMethod,
                        billDateTime: widget.billDateTime,
                        cashReceived: double.parse(_cashController.text),
                      ),
                    ),
                  );
                },
                child: const Text('Sent Receipt on WhatsApp'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      print('Error saving bill: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save sale: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyCode = Provider.of<CurrencyProvider>(context).currencyCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Cash Payment"),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Total Amount:", style: TextStyle(fontSize: 18)),
                Text(
                  "${currencyCode.isEmpty ? 'Rs.' : currencyCode} ${widget.totalAmount.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: _showAddNoteDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[300],
                foregroundColor: Colors.black,
              ),
              child: const Text("Add Note"),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _cashController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: "Enter Cash Received",
                prefixText: "${currencyCode.isEmpty ? 'Rs.' : currencyCode} ",
                border: const OutlineInputBorder(),
              ),
              onChanged: _calculateChange,
            ),
            const SizedBox(height: 15),
            if (_change >= 0)
              Text(
                "Change: ${currencyCode.isEmpty ? 'Rs.' : currencyCode} ${_change.toStringAsFixed(2)}",
                style: const TextStyle(fontSize: 16, color: Colors.green),
              )
            else
              Text(
                "Insufficient amount: ${currencyCode.isEmpty ? 'Rs.' : currencyCode} ${(-_change).toStringAsFixed(2)} needed",
                style: const TextStyle(fontSize: 16, color: Colors.red),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _showSuccessAndBill,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text(
                  "Received By Cash",
                  style: TextStyle(fontSize: 18, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}