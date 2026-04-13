import 'package:flutter/material.dart';

class PurchaseReturnPage extends StatefulWidget {
  @override
  _PurchaseReturnPageState createState() => _PurchaseReturnPageState();
}

class _PurchaseReturnPageState extends State<PurchaseReturnPage> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedCategory;
  String? _selectedProduct;
  String? _quantity;
  String? _reason;

  bool _isSubmitted = false;

  final List<String> categories = ['Yogurt', 'Milk', 'Cheese'];
  final Map<String, List<String>> productsByCategory = {
    'Yogurt': ['Anchor Masala', 'Highland Vanilla'],
    'Milk': ['Fresh Milk 1L', 'Powder Milk 500g'],
    'Cheese': ['Mozzarella', 'Cheddar'],
  };

  List<String> get productList => _selectedCategory != null
      ? productsByCategory[_selectedCategory!] ?? []
      : [];

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSubmitted = true;
      });
    }
  }

  void _resetForm() {
    setState(() {
      _isSubmitted = false;
      _selectedCategory = null;
      _selectedProduct = null;
      _quantity = null;
      _reason = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isSubmitted ? Colors.blueGrey[900] : Colors.grey[100],
      appBar: AppBar(
        title: Text('Purchase Return'),
        backgroundColor: _isSubmitted ? Colors.blueGrey[900] : Colors.blue,
      ),
      body: _isSubmitted
          ? _buildSuccessScreen()
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                onChanged: () => setState(() {}),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DropdownButtonFormField<String>(
                      value: _selectedCategory,
                      hint: Text("Choose Category"),
                      items: categories
                          .map((cat) =>
                              DropdownMenuItem(value: cat, child: Text(cat)))
                          .toList(),
                      onChanged: (val) {
                        setState(() {
                          _selectedCategory = val;
                          _selectedProduct = null;
                        });
                      },
                      validator: (val) =>
                          val == null ? 'Please select category' : null,
                    ),
                    SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedProduct,
                      hint: Text("Select Product"),
                      items: productList
                          .map((prod) =>
                              DropdownMenuItem(value: prod, child: Text(prod)))
                          .toList(),
                      onChanged: (val) =>
                          setState(() => _selectedProduct = val),
                      validator: (val) =>
                          val == null ? 'Please select product' : null,
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Quantity',
                        hintText: 'e.g., 12',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (val) => _quantity = val,
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Enter quantity' : null,
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      decoration: InputDecoration(
                        labelText: 'Reason',
                        hintText: 'e.g., Date Expired',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => _reason = val,
                      validator: (val) =>
                          val == null || val.isEmpty ? 'Enter reason' : null,
                    ),
                    SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _formKey.currentState?.validate() == true
                          ? _submitForm
                          : null,
                      child: Text("Return Product"),
                      style: ElevatedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        backgroundColor:
                            _formKey.currentState?.validate() == true
                                ? Colors.blue[900]
                                : Colors.grey,
                      ),
                    )
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSuccessScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_outline, color: Colors.white, size: 80),
          SizedBox(height: 20),
          Text(
            'Product\nReturned Successfully',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 30),
          ElevatedButton(
            onPressed: _resetForm,
            child: Text("Back to Home"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              padding: EdgeInsets.symmetric(horizontal: 30, vertical: 12),
            ),
          )
        ],
      ),
    );
  }
}
