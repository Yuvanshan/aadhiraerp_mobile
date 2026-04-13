import 'package:flutter/material.dart';
import 'package:drift/drift.dart' as drift;
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/presentation/pages/supplier/supplier_list_page.dart'
    hide Supplier;
import 'package:provider/provider.dart';

class PurchasingScreen extends StatefulWidget {
  @override
  _PurchasingScreenState createState() => _PurchasingScreenState();
}

class _PurchasingScreenState extends State<PurchasingScreen> {
  final _formKey = GlobalKey<FormState>();
  List<CartItem> _cartItems = [];
  double _subTotal = 0.0;
  double _discount = 0.0;
  double _totalTax = 0.0;
  double _grandTotal = 0.0;
  String? _selectedSupplier;
  List<Supplier> _suppliers = [];
  List<Category> _categories = [];
  List<Product> _products = [];
  bool _isAddingItem = false;
  final _priceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSuppliersAndCategories();
    _loadCategoriesAndProducts();
    _calculateTotals();
  }

  Future<void> _loadSuppliersAndCategories() async {
    final db = Provider.of<AppDatabase>(context, listen: false);
    final suppliers = await db.getAllSuppliers();
    setState(() {
      _suppliers = suppliers;
      _selectedSupplier = suppliers.isNotEmpty ? suppliers.first.name : null;
    });
  }

  Future<void> _loadCategoriesAndProducts() async {
    final db = Provider.of<AppDatabase>(context, listen: false);
    final categories = await db.getAllCategories();
    final products = await db.getAllProducts();
    setState(() {
      _categories = categories;
      _products = products;
    });
  }

  void _addItem() {
    setState(() {
      _isAddingItem = true;
    });
  }

  void _calculateTotals() {
    _subTotal = _cartItems.fold(
      0.0,
      (sum, item) => sum + (item.qty * item.price),
    );
    _discount = _cartItems.fold(0.0, (sum, item) => sum + item.discount);
    _totalTax = _subTotal * 0.05; // Example tax of 5%
    _grandTotal = _subTotal - _discount + _totalTax;
    setState(() {});
  }

  void _saveNewItem(
    String itemName,
    int qty,
    double price, {
    int freeItems = 0,
    double discount = 0.0,
    double tax = 0.0,
  }) {
    setState(() {
      _cartItems.add(
        CartItem(
          id: _cartItems.length + 1,
          itemName: itemName,
          qty: qty,
          price: price,
          freeItems: freeItems,
          discount: discount,
        ),
      );
      _isAddingItem = false;
      _calculateTotals();
    });
    Navigator.pop(context); // Close the add item dialog
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Purchasing'),
        backgroundColor: Color(0xFF1A3C78),
      ),
      body: _isAddingItem
          ? _buildAddItemDialog(context)
          : Padding(
              padding: EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Supplier', style: TextStyle(color: Colors.grey)),
                    SizedBox(height: 5),
                    DropdownButtonFormField<String>(
                      value: _selectedSupplier,
                      hint: Text('Choose Supplier'),
                      items: _suppliers.map((supplier) {
                        return DropdownMenuItem<String>(
                          value: supplier.name,
                          child: Text(supplier.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedSupplier = value;
                        });
                      },
                      decoration: InputDecoration(
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                    SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _addItem,
                      child: Text('Add New Item'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[400],
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    SizedBox(height: 10),
                    Expanded(
                      child: Card(
                        color: Colors.grey[300],
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: _cartItems.isEmpty
                              ? Center(child: Text('No items added'))
                              : ListView.builder(
                                  itemCount: _cartItems.length,
                                  itemBuilder: (context, index) {
                                    final item = _cartItems[index];
                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 4.0,
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'S.No: ${item.id}, Item: ${item.itemName}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              'Qty: ${item.qty}, Free: ${item.freeItems}, Price: ${item.price.toStringAsFixed(2)}, Disc: ${item.discount.toStringAsFixed(2)}, Total: ${((item.qty * item.price) - item.discount).toStringAsFixed(2)}',
                                              textAlign: TextAlign.right,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ),
                    Card(
                      color: Colors.grey[200],
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Sub Total'),
                                Text(_subTotal.toStringAsFixed(2)),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Discount'),
                                Text(_discount.toStringAsFixed(2)),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Total Tax'),
                                Text(_totalTax.toStringAsFixed(2)),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Grand Total'),
                                Text(_grandTotal.toStringAsFixed(2)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ElevatedButton(
                          onPressed: () {},
                          child: Text('Cash'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                            minimumSize: Size(150, 40),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () {},
                          child: Text('Card'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                            minimumSize: Size(150, 40),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () {},
                      child: Text('Purchase Now'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF1A3C78),
                        minimumSize: Size(double.infinity, 40),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildAddItemDialog(BuildContext context) {
    String? _selectedCategory;
    String? _selectedProduct;
    final _qtyController = TextEditingController();
    final _freeItemsController = TextEditingController();
    final _discountPercentageController = TextEditingController();
    final _discountAmountController = TextEditingController();
    final _taxController = TextEditingController();

    void _calculateDiscountAmount() {
      final qty = int.tryParse(_qtyController.text) ?? 0;
      final price = double.tryParse(_priceController.text) ?? 0.0;
      final discountPercentage =
          double.tryParse(_discountPercentageController.text) ?? 0.0;
      final totalPrice = qty * price;
      final discountAmount = totalPrice * (discountPercentage / 100);
      _discountAmountController.text = discountAmount.toStringAsFixed(2);
    }

    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Supplier', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  DropdownButtonFormField<String>(
                    value: _selectedSupplier,
                    hint: Text('Choose Supplier'),
                    items: _suppliers.map((supplier) {
                      return DropdownMenuItem<String>(
                        value: supplier.name,
                        child: Text(supplier.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedSupplier = value;
                      });
                    },
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text('Category', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    hint: Text('Select Category'),
                    items: _categories.map((category) {
                      return DropdownMenuItem<String>(
                        value: category.name,
                        child: Text(category.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value;
                      });
                    },
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text('Product Name', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  DropdownButtonFormField<String>(
                    value: _selectedProduct,
                    hint: Text('Select Product'),
                    items: _products.map((product) {
                      return DropdownMenuItem<String>(
                        value: product.name,
                        child: Text(product.name),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedProduct = value;
                        final selectedProduct = _products.firstWhere(
                          (p) => p.name == value,
                          orElse: () => Product(
                            id: 0,
                            name: '',
                            sellingPrice: 0.0,
                            purchasedPrice: 0.0,
                            profitPercentage: 0.0,
                            mrp: 0.0,
                            imagePath: null,
                            category: '',
                            totalQty: 0,
                            alertQty: 0,
                            sellByUnit: false,
                            barcode: null,
                            expiryDate: null,
                            expiryAlertDays: null,
                            useBatches: false,
                          ),
                        );
                        _priceController.text = selectedProduct.purchasedPrice
                            .toStringAsFixed(2);
                        _calculateDiscountAmount();
                      });
                    },
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text('Price', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    readOnly: true,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text('Quantity', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  TextFormField(
                    controller: _qtyController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                    onChanged: (value) => _calculateDiscountAmount(),
                  ),
                  SizedBox(height: 10),
                  Text('Free Items', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  TextFormField(
                    controller: _freeItemsController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Discount Percentage',
                    style: TextStyle(color: Colors.grey),
                  ),
                  SizedBox(height: 5),
                  TextFormField(
                    controller: _discountPercentageController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                    onChanged: (value) => _calculateDiscountAmount(),
                  ),
                  SizedBox(height: 10),
                  Text('Discount Amount', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  TextFormField(
                    controller: _discountAmountController,
                    keyboardType: TextInputType.number,
                    readOnly: true,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text('Tax', style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 5),
                  TextFormField(
                    controller: _taxController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[200],
                    ),
                  ),
                  SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ElevatedButton(
                        onPressed: () {
                          final qty = int.tryParse(_qtyController.text) ?? 0;
                          final price =
                              double.tryParse(_priceController.text) ?? 0.0;
                          final freeItems =
                              int.tryParse(_freeItemsController.text) ?? 0;
                          final discount =
                              double.tryParse(_discountAmountController.text) ??
                              0.0;
                          final tax =
                              double.tryParse(_taxController.text) ?? 0.0;
                          _saveNewItem(
                            _selectedProduct ?? '',
                            qty,
                            price,
                            freeItems: freeItems,
                            discount: discount,
                            tax: tax,
                          );
                        },
                        child: Text('Add Item'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          minimumSize: Size(150, 40),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _isAddingItem = false;
                          });
                          Navigator.pop(context);
                        },
                        child: Text('Cancel'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          minimumSize: Size(150, 40),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CartItem {
  final int id;
  String itemName;
  int qty;
  double price;
  int freeItems;
  double discount;

  CartItem({
    required this.id,
    required this.itemName,
    required this.qty,
    required this.price,
    required this.freeItems,
    required this.discount,
  });
}
