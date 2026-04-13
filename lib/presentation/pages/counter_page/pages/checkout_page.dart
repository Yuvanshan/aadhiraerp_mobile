import 'dart:io';
import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aadhira_erp/data/database.dart' hide CartItem;
import 'package:aadhira_erp/models/cart_item.dart';
import 'package:aadhira_erp/presentation/pages/payment_page/cash_payment_page.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class CheckoutPage extends StatefulWidget {
  final List<CartItem> cartItems;

  const CheckoutPage({super.key, required this.cartItems});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final db = AppDatabase();
  late List<CartItem> cartItems;

  @override
  void initState() {
    super.initState();
    cartItems = widget.cartItems;
    debugPrint('Initial cartItems count: ${cartItems.length}');
    debugPrint('Initial totalAmount: $totalAmount');
  }

  int get totalItems => cartItems.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount => cartItems.fold(
    0,
    (sum, item) => sum + (item.product.sellingPrice * item.quantity),
  );

  Future<bool> _validateStock() async {
    for (var item in cartItems) {
      final product = await (db.select(
        db.products,
      )..where((tbl) => tbl.id.equals(item.product.id))).getSingleOrNull();
      if (product == null || product.totalQty < item.quantity) {
        return false;
      }
    }
    return true;
  }

  Future<void> _saveForLater() async {
    final billNo = const Uuid().v4();
    final billDateTime = DateTime.now();
    final billItems = cartItems
        .map(
          (item) => BillItemsCompanion(
            billNo: drift.Value(billNo),
            itemName: drift.Value(item.product.name),
            quantity: drift.Value(item.quantity),
            unitPrice: drift.Value(item.product.sellingPrice),
            productId: drift.Value(item.product.id),
          ),
        )
        .toList();

    final bill = BillsCompanion(
      billNo: drift.Value(billNo),
      userName: const drift.Value('Cashier'),
      amount: drift.Value(totalAmount),
      totalItems: drift.Value(totalItems),
      paidBy: const drift.Value('Pending'),
      billDateTime: drift.Value(billDateTime),
    );

    await db.into(db.bills).insert(bill);
    for (var item in billItems) {
      await db.into(db.billItems).insert(item);
    }

    for (var item in cartItems) {
      await (db.update(
        db.products,
      )..where((tbl) => tbl.id.equals(item.product.id))).write(
        ProductsCompanion(
          totalQty: drift.Value(item.product.totalQty - item.quantity),
        ),
      );
    }

    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Bill saved for later')));

    Navigator.of(context).pop();
  }

  Future<void> _showCustomerDetailsDialog() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    String paymentMethod = 'Cash';
    List<Customer> customers = [];

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Customer Details'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Autocomplete<String>(
                    optionsBuilder: (TextEditingValue textEditingValue) async {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<String>.empty();
                      }
                      customers = await db.getAllCustomers();
                      return customers
                          .where(
                            (customer) => customer.name.toLowerCase().contains(
                              textEditingValue.text.toLowerCase(),
                            ),
                          )
                          .map((customer) => customer.name)
                          .toList();
                    },
                    onSelected: (String selection) {
                      nameController.text = selection;
                      final selectedCustomer = customers.firstWhere(
                        (customer) => customer.name == selection,
                        orElse: () => Customer(
                          id: 0,
                          name: selection,
                          phoneNumber: '',
                          email: null,
                          address: null,
                        ),
                      );
                      phoneController.text = selectedCustomer.phoneNumber;
                    },
                    fieldViewBuilder:
                        (context, controller, focusNode, onFieldSubmitted) {
                          nameController.text = controller.text;
                          return TextField(
                            controller: controller,
                            focusNode: focusNode,
                            decoration: const InputDecoration(
                              labelText: 'Customer Name',
                              border: OutlineInputBorder(),
                              hintText: 'Type to search or enter new customer',
                            ),
                            onSubmitted: (value) => onFieldSubmitted(),
                          );
                        },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4.0,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 200),
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (context, index) {
                                final option = options.elementAt(index);
                                return ListTile(
                                  title: Text(option),
                                  onTap: () => onSelected(option),
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Customer Phone Number',
                      border: OutlineInputBorder(),
                      hintText: 'Enter phone number',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButton<String>(
                    value: paymentMethod,
                    isExpanded: true,
                    items: ['Cash', 'Card', 'Credit']
                        .map(
                          (method) => DropdownMenuItem(
                            value: method,
                            child: Text(method),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          paymentMethod = value;
                        });
                      }
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    if (nameController.text.isEmpty ||
                        phoneController.text.isEmpty) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please fill in all fields'),
                        ),
                      );
                      return;
                    }

                    // Check if customer already exists
                    final existingCustomer = customers.firstWhere(
                      (customer) => customer.name == nameController.text,
                      orElse: () => Customer(
                        id: 0,
                        name: '',
                        phoneNumber: '',
                        email: null,
                        address: null,
                      ),
                    );

                    if (existingCustomer.id == 0) {
                      // Customer does not exist, insert new customer
                      final customer = CustomersCompanion(
                        name: drift.Value(nameController.text),
                        phoneNumber: drift.Value(phoneController.text),
                        email: const drift.Value.absent(),
                        address: const drift.Value.absent(),
                      );
                      await db.insertCustomer(customer);
                    } else if (existingCustomer.phoneNumber !=
                        phoneController.text) {
                      // Update phone number if it has changed
                      await db.updateCustomer(
                        existingCustomer.id as Customer,
                        CustomersCompanion(
                          phoneNumber: drift.Value(phoneController.text),
                        ),
                      );
                    }

                    Navigator.of(context).pop(true);
                  },
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;

    final isStockValid = await _validateStock();
    if (!isStockValid) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Insufficient stock for some items')),
      );
      return;
    }

    final billNo = const Uuid().v4();
    final billDateTime = DateTime.now();
    final billItems = cartItems
        .map(
          (item) => BillItemsCompanion(
            billNo: drift.Value(billNo),
            itemName: drift.Value(item.product.name),
            quantity: drift.Value(item.quantity),
            unitPrice: drift.Value(item.product.sellingPrice),
            productId: drift.Value(item.product.id),
          ),
        )
        .toList();

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CashPaymentPage(
          billNo: billNo,
          customerName: nameController.text,
          totalAmount: totalAmount,
          totalItems: totalItems,
          billItems: billItems,
          paymentMethod: paymentMethod,
          billDateTime: billDateTime,
          cartItems: cartItems, // Pass cartItems for stock validation
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Checkout'),
            actions: [
              IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () {
                  setState(() {
                    cartItems.clear();
                  });
                },
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    return ListTile(
                      leading: const Icon(Icons.inventory_2),
                      title: Text(item.product.name),
                      subtitle: Text(
                        'Qty: ${item.quantity} × ${currencyProvider.formatCurrency(item.product.sellingPrice)}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            currencyProvider.formatCurrency(
                              item.product.sellingPrice * item.quantity,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () async {
                              final quantityController = TextEditingController(
                                text: item.quantity.toString(),
                              );
                              await showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: Text('Edit ${item.product.name}'),
                                  content: TextField(
                                    controller: quantityController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                    decoration: const InputDecoration(
                                      labelText: 'Quantity',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.of(context).pop(),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        final newQuantity = int.tryParse(
                                          quantityController.text,
                                        );
                                        if (newQuantity != null &&
                                            newQuantity >= 0) {
                                          _updateCartItemQuantity(
                                            index,
                                            newQuantity,
                                          );
                                          Navigator.of(context).pop();
                                        } else {
                                          if (!mounted) return;
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Enter a valid quantity',
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      child: const Text('Save'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () => _removeCartItem(index),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.black,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total Items: $totalItems',
                          style: const TextStyle(color: Colors.white),
                        ),
                        Text(
                          'Total: ${currencyProvider.formatCurrency(totalAmount)}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: _saveForLater,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Save for Later'),
                        ),
                        ElevatedButton(
                          onPressed: _showCustomerDetailsDialog,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A3C34),
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Proceed to Payment'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _removeCartItem(int index) {
    setState(() {
      cartItems.removeAt(index);
    });
  }

  void _updateCartItemQuantity(int index, int newQuantity) {
    setState(() {
      if (newQuantity <= 0) {
        cartItems.removeAt(index);
      } else {
        cartItems[index].quantity = newQuantity;
      }
    });
  }
}

class PaymentPage extends StatelessWidget {
  final String billNo;
  final String customerName;
  final double totalAmount;
  final int totalItems;
  final List<BillItemsCompanion> billItems;
  final String paymentMethod;
  final DateTime billDateTime;

  const PaymentPage({
    super.key,
    required this.billNo,
    required this.customerName,
    required this.totalAmount,
    required this.totalItems,
    required this.billItems,
    required this.paymentMethod,
    required this.billDateTime,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text('Payment - Bill No: $billNo'),
            automaticallyImplyLeading: false,
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                Text(
                  'Bill No: $billNo',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('Customer: $customerName'),
                const SizedBox(height: 4),
                Text('Payment Method: $paymentMethod'),
                const SizedBox(height: 4),
                Text(
                  'Date: ${billDateTime.toLocal().toString().split('.')[0]}',
                ),
                const SizedBox(height: 4),
                Text(
                  'Time: ${TimeOfDay.fromDateTime(billDateTime).format(context)}',
                ),
                const Divider(height: 24),
                const Text(
                  'Items Billed:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...billItems.map(
                  (item) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.itemName.value),
                    subtitle: Text(
                      'Qty: ${item.quantity.value} × ${currencyProvider.formatCurrency(item.unitPrice.value)}',
                    ),
                    trailing: Text(
                      currencyProvider.formatCurrency(
                        item.unitPrice.value * item.quantity.value,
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
                      'Total Items:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text('$totalItems', style: const TextStyle(fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 8),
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
                      currencyProvider.formatCurrency(totalAmount),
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
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1A3C34),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Done', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
