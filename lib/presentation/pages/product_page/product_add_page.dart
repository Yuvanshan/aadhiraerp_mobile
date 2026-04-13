import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/presentation/pages/product_page/product_list_page.dart';
import 'package:drift/drift.dart' as drift;
import 'package:barcode_scan2/barcode_scan2.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:barcode_widget/barcode_widget.dart';

class ProductAddPage extends StatefulWidget {
  const ProductAddPage({super.key});

  @override
  _ProductAddPageState createState() => _ProductAddPageState();
}

class _ProductAddPageState extends State<ProductAddPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _purchasedPriceController = TextEditingController();
  final _profitController = TextEditingController();
  final _mrpController = TextEditingController();
  final _categoryController = TextEditingController();
  final _totalQtyController = TextEditingController();
  final _alertQtyController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _batchNumberController = TextEditingController();
  String? _imagePath;
  bool _sellByUnit = true;
  bool _useBatches = false;
  DateTime? _expiryDate;
  int? _expiryAlertDays;
  final List<Map<String, dynamic>> _batches = [];
  final audioPlayer = AudioPlayer();
  final db = AppDatabase();
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await db.getAllCategories();
    setState(() {
      _categories = categories;
    });
  }

  void _calculateProfit() {
    final sellingText = _sellingPriceController.text;
    final costText = _purchasedPriceController.text;

    final sellingPrice = double.tryParse(sellingText) ?? 0;
    final costPrice = double.tryParse(costText) ?? 0;

    if (costPrice <= 0 || sellingPrice < costPrice) {
      _profitController.text = '0.00';
      return;
    }

    final profitPercentage = ((sellingPrice - costPrice) / costPrice * 100);
    _profitController.text = profitPercentage.toStringAsFixed(2);
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _imagePath = pickedFile.path;
      });
    }
  }

  void _showCustomPopup(String message, {bool isSuccess = true}) {
    final icon = isSuccess
        ? const Icon(Icons.check_circle, color: Colors.green, size: 50)
        : const Icon(Icons.error, color: Colors.red, size: 50);

    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (context) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: AlertDialog(
          backgroundColor: Colors.white.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 15),
              Text(
                message,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        if (isSuccess) Navigator.of(context).pop();
      }
    });
  }

  Future<void> _saveProduct() async {
    if (_formKey.currentState!.validate()) {
      final db = AppDatabase();
      final sellingPrice = double.tryParse(_sellingPriceController.text);
      final costPrice = double.tryParse(_purchasedPriceController.text);
      final profit = double.tryParse(_profitController.text);
      final totalQty = int.tryParse(_totalQtyController.text);
      final alertQty = int.tryParse(_alertQtyController.text);

      if (sellingPrice == null ||
          costPrice == null ||
          profit == null ||
          totalQty == null ||
          alertQty == null) {
        _showCustomPopup('❌ Invalid number format', isSuccess: false);
        return;
      }

      // Validate barcode for Code128 compatibility
      final barcode = _barcodeController.text.isEmpty
          ? null
          : _barcodeController.text;
      if (barcode != null && !Barcode.code128().isValid(barcode)) {
        _showCustomPopup(
          '❌ Invalid barcode format. Use alphanumeric characters only.',
          isSuccess: false,
        );
        return;
      }

      final product = ProductsCompanion(
        name: drift.Value(_nameController.text),
        sellingPrice: drift.Value(sellingPrice),
        purchasedPrice: drift.Value(costPrice),
        profitPercentage: drift.Value(profit),
        mrp: drift.Value(double.parse(_mrpController.text)),
        imagePath: drift.Value(_imagePath),
        category: drift.Value(_categoryController.text),
        totalQty: drift.Value(totalQty),
        alertQty: drift.Value(alertQty),
        sellByUnit: drift.Value(_sellByUnit),
        barcode: drift.Value(barcode),
        expiryDate: drift.Value(_useBatches ? null : _expiryDate),
        expiryAlertDays: drift.Value(_useBatches ? null : _expiryAlertDays),
        useBatches: drift.Value(_useBatches),
      );

      final batches = _useBatches
          ? _batches.map((batch) {
              return BatchesCompanion(
                batchNumber: drift.Value(batch['batchNumber'] as String),
                quantity: drift.Value(batch['quantity'] as int),
                expiryDate: drift.Value(batch['expiryDate'] as DateTime?),
                expiryAlertDays: drift.Value(batch['expiryAlertDays'] as int?),
              );
            }).toList()
          : <BatchesCompanion>[];

      if (_useBatches && batches.isEmpty) {
        _showCustomPopup(
          '❌ At least one batch is required when batch tracking is enabled',
          isSuccess: false,
        );
        return;
      }

      if (_useBatches) {
        final batchTotalQty = _batches.fold<int>(
          0,
          (sum, batch) => sum + (batch['quantity'] as int),
        );
        if (batchTotalQty != totalQty) {
          _showCustomPopup(
            '❌ Total batch quantity must equal product total quantity',
            isSuccess: false,
          );
          return;
        }
      }

      try {
        final existing = await db.getProductByName(_nameController.text);
        await db.transaction(() async {
          if (existing.isNotEmpty) {
            // Product exists, update it
            final existingProduct = existing.first;
            if (!_useBatches && existingProduct.useBatches) {
              _showCustomPopup(
                '❌ Cannot convert batch-tracked product to non-batch product',
                isSuccess: false,
              );
              return;
            }

            // Update product details
            await db
                .update(db.products)
                .replace(
                  ProductsCompanion(
                    id: drift.Value(existingProduct.id),
                    name: product.name,
                    sellingPrice: product.sellingPrice,
                    purchasedPrice: product.purchasedPrice,
                    profitPercentage: product.profitPercentage,
                    mrp: product.mrp,
                    imagePath: product.imagePath,
                    category: product.category,
                    totalQty: product.totalQty,
                    alertQty: product.alertQty,
                    sellByUnit: product.sellByUnit,
                    barcode: product.barcode,
                    expiryDate: product.expiryDate,
                    expiryAlertDays: product.expiryAlertDays,
                    useBatches: product.useBatches,
                  ),
                );

            // If using batches, add new batches
            if (_useBatches) {
              for (var batch in batches) {
                await db
                    .into(db.batches)
                    .insert(
                      batch.copyWith(
                        productId: drift.Value(existingProduct.id),
                      ),
                    );
              }
            }
            _showCustomPopup('✅ Product updated successfully!');
          } else {
            // Product does not exist, insert new product
            final productId = await db.into(db.products).insert(product);
            // Insert batches with the new product ID
            if (_useBatches) {
              for (var batch in batches) {
                await db
                    .into(db.batches)
                    .insert(batch.copyWith(productId: drift.Value(productId)));
              }
            }
            _showCustomPopup('✅ Product added successfully!');
          }
        });
      } catch (e) {
        _showCustomPopup('⛔ Error: ${e.toString()}', isSuccess: false);
      }
    }
  }

  Future<void> _scanBarcode() async {
    try {
      var result = await BarcodeScanner.scan();
      final barcode = result.rawContent;
      if (barcode.isNotEmpty && Barcode.code128().isValid(barcode)) {
        setState(() => _barcodeController.text = barcode);
        await audioPlayer.play(AssetSource('sounds/beep.mp3'));
      } else {
        _showCustomPopup(
          '❌ Scanned barcode is invalid for Code128',
          isSuccess: false,
        );
      }
    } catch (e) {
      _showCustomPopup('Failed to scan barcode: $e', isSuccess: false);
    }
  }

  void _autoGenerateBarcode() {
    final uniqueId = DateTime.now().millisecondsSinceEpoch.toString();
    final barcode = '$uniqueId';
    setState(() => _barcodeController.text = barcode);
  }

  void _addBatch() {
    final batchNumber = _batchNumberController.text;
    final quantity = int.tryParse(_totalQtyController.text) ?? 0;
    if (batchNumber.isEmpty || quantity <= 0) {
      _showCustomPopup(
        '❌ Batch number and quantity are required',
        isSuccess: false,
      );
      return;
    }
    setState(() {
      _batches.add({
        'batchNumber': batchNumber,
        'quantity': quantity,
        'expiryDate': _expiryDate,
        'expiryAlertDays': _expiryAlertDays,
      });
      _batchNumberController.clear();
      _totalQtyController.clear();
      _expiryDate = null;
      _expiryAlertDays = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0A1A3C), Color(0xFF1A3C78), Color(0xFF2E5A9C)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -size.width * 0.2,
              right: -size.width * 0.1,
              child: Container(
                width: size.width * 0.6,
                height: size.width * 0.6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Add New Product',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 30),
                            GestureDetector(
                              onTap: _pickImage,
                              child: Container(
                                height: 150,
                                width: 150,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                  image: _imagePath != null
                                      ? DecorationImage(
                                          image: FileImage(File(_imagePath!)),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                                child: _imagePath == null
                                    ? Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: const [
                                          Icon(
                                            Icons.add_a_photo,
                                            color: Colors.white,
                                            size: 40,
                                          ),
                                          SizedBox(height: 10),
                                          Text(
                                            'Add Photo',
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 30),
                            _buildFormSection('Product Details', [
                              _buildInputField(
                                'Product Name',
                                _nameController,
                                validator: (value) =>
                                    value!.isEmpty ? 'Required' : null,
                              ),
                              _buildPriceRow(),
                              _buildInputField(
                                'MRP',
                                _mrpController,
                                hint: 'Market Retail Price',
                                validator: (value) =>
                                    value!.isEmpty ? 'Required' : null,
                              ),
                            ]),
                            _buildFormSection('Inventory Management', [
                              _buildDropdownField(),
                              _buildStockInputs(),
                            ]),
                            _buildFormSection('Selling Method', [
                              _buildRadioOptions(),
                            ]),
                            _buildFormSection('Additional Info', [
                              _buildBarcodeField(),
                              _buildExpiryFields(),
                            ]),
                            _buildFormSection('Batch Management', [
                              _buildBatchOptions(),
                              if (_useBatches) _buildBatchInputFields(),
                              if (_useBatches && _batches.isNotEmpty)
                                _buildBatchList(),
                            ]),
                            const SizedBox(height: 30),
                            _buildActionButton(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProductListPage()),
        ),
        backgroundColor: Colors.tealAccent,
        child: const Icon(Icons.list, color: Colors.black),
      ),
    );
  }

  Widget _buildFormSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 15),
        ...children,
        const Divider(height: 40, color: Colors.white24),
      ],
    );
  }

  Widget _buildInputField(
    String label,
    TextEditingController controller, {
    String? hint,
    String? Function(String?)? validator,
    Function(String)? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          floatingLabelBehavior: FloatingLabelBehavior.always,
          labelStyle: const TextStyle(color: Colors.white70),
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.tealAccent),
          ),
        ),
        validator: validator,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildPriceRow() {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: _sellingPriceController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Selling Price',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              labelStyle: const TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.tealAccent),
              ),
            ),
            keyboardType: TextInputType.number,
            validator: (value) => value!.isEmpty ? 'Required' : null,
            onChanged: (_) => _calculateProfit(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: _purchasedPriceController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Cost Price',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              labelStyle: const TextStyle(color: Colors.white70),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: 0.4),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.tealAccent),
              ),
            ),
            keyboardType: TextInputType.number,
            validator: (value) => value!.isEmpty ? 'Required' : null,
            onChanged: (_) => _calculateProfit(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: _profitController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Profit %',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              labelStyle: const TextStyle(color: Colors.white70),
              suffixText: '%',
            ),
            readOnly: true,
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownField() {
    return DropdownButtonFormField<String>(
      value: _categoryController.text.isEmpty ? null : _categoryController.text,
      dropdownColor: const Color(0xFF1A3C78),
      style: const TextStyle(color: Colors.white70),
      decoration: InputDecoration(
        labelText: 'Category',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
        ),
      ),
      items: _categories.map((category) {
        return DropdownMenuItem(
          value: category.name,
          child: Text(
            category.name,
            style: const TextStyle(color: Colors.white70),
          ),
        );
      }).toList(),
      onChanged: (value) => _categoryController.text = value!,
      validator: (value) => value == null ? 'Required' : null,
    );
  }

  Widget _buildStockInputs() {
    return Row(
      children: [
        Expanded(
          child: _buildInputField(
            'Total Stock',
            _totalQtyController,
            validator: (value) => value!.isEmpty ? 'Required' : null,
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _buildInputField(
            'Low Stock Alert',
            _alertQtyController,
            validator: (value) => value!.isEmpty ? 'Required' : null,
          ),
        ),
      ],
    );
  }

  Widget _buildRadioOptions() {
    return Column(
      children: [
        RadioListTile<bool>(
          title: const Text(
            'Sell by Unit',
            style: TextStyle(color: Colors.white),
          ),
          value: true,
          groupValue: _sellByUnit,
          activeColor: Colors.tealAccent,
          onChanged: (value) => setState(() => _sellByUnit = value!),
        ),
        RadioListTile<bool>(
          title: const Text(
            'Sell by Weight/Volume',
            style: TextStyle(color: Colors.white),
          ),
          subtitle: const Text(
            'e.g., 1kg = 1000g',
            style: TextStyle(color: Colors.white70),
          ),
          value: false,
          groupValue: _sellByUnit,
          activeColor: Colors.tealAccent,
          onChanged: (value) => setState(() => _sellByUnit = value!),
        ),
      ],
    );
  }

  Widget _buildBarcodeField() {
    return Column(
      children: [
        Row(
          children: [
            Checkbox(
              value: _barcodeController.text.isNotEmpty,
              activeColor: Colors.tealAccent,
              onChanged: (value) => setState(() {
                if (value!) {
                  _barcodeController.text = _barcodeController.text.isEmpty
                      ? 'ADHR00001'
                      : _barcodeController.text;
                } else {
                  _barcodeController.clear();
                }
              }),
            ),
            Expanded(
              child: _buildInputField(
                'Barcode',
                _barcodeController,
                onChanged: (value) => setState(() {}),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          children: [
            ElevatedButton.icon(
              onPressed: _scanBarcode,
              icon: const Icon(Icons.camera_alt, color: Colors.black),
              label: const Text('Scan', style: TextStyle(color: Colors.black)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _autoGenerateBarcode,
              icon: const Icon(Icons.auto_fix_high, color: Colors.black),
              label: const Text(
                'Auto Generate',
                style: TextStyle(color: Colors.black),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExpiryFields() {
    return Column(
      children: [
        Row(
          children: [
            Checkbox(
              value: _expiryDate != null,
              activeColor: Colors.tealAccent,
              onChanged: _useBatches
                  ? null
                  : (value) => setState(() {
                      if (!value!) _expiryDate = null;
                    }),
            ),
            Expanded(
              child: InkWell(
                onTap: _useBatches
                    ? null
                    : () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) setState(() => _expiryDate = date);
                      },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Expiry Date',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  child: Text(
                    _expiryDate == null
                        ? 'Select Date'
                        : '${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Checkbox(
              value: _expiryAlertDays != null,
              activeColor: Colors.tealAccent,
              onChanged: _useBatches
                  ? null
                  : (value) => setState(() {
                      if (value!) {
                        _expiryAlertDays ??= 20;
                      } else {
                        _expiryAlertDays = null;
                      }
                    }),
            ),
            Expanded(
              child: TextFormField(
                enabled: _expiryAlertDays != null && !_useBatches,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Expiry Alert',
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: 'Days before expiry',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) => _expiryAlertDays = int.tryParse(value),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBatchOptions() {
    return Column(
      children: [
        CheckboxListTile(
          title: const Text(
            'Enable Batch Tracking',
            style: TextStyle(color: Colors.white),
          ),
          value: _useBatches,
          activeColor: Colors.tealAccent,
          onChanged: (value) => setState(() {
            _useBatches = value!;
            if (!_useBatches) {
              _batches.clear();
              _batchNumberController.clear();
            }
          }),
        ),
      ],
    );
  }

  Widget _buildBatchInputFields() {
    return Column(
      children: [
        _buildInputField(
          'Batch Number',
          _batchNumberController,
          validator: (value) => value!.isEmpty ? 'Required' : null,
        ),
        _buildInputField(
          'Batch Quantity',
          _totalQtyController,
          validator: (value) => value!.isEmpty ? 'Required' : null,
          onChanged: (_) => setState(() {}),
        ),
        Row(
          children: [
            Checkbox(
              value: _expiryDate != null,
              activeColor: Colors.tealAccent,
              onChanged: (value) => setState(() {
                if (!value!) _expiryDate = null;
              }),
            ),
            Expanded(
              child: InkWell(
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );
                  if (date != null) setState(() => _expiryDate = date);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Batch Expiry Date',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  child: Text(
                    _expiryDate == null
                        ? 'Select Date'
                        : '${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Checkbox(
              value: _expiryAlertDays != null,
              activeColor: Colors.tealAccent,
              onChanged: (value) => setState(() {
                if (value!) {
                  _expiryAlertDays ??= 20;
                } else {
                  _expiryAlertDays = null;
                }
              }),
            ),
            Expanded(
              child: TextFormField(
                enabled: _expiryAlertDays != null,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Batch Expiry Alert',
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: 'Days before expiry',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) => _expiryAlertDays = int.tryParse(value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _addBatch,
          icon: const Icon(Icons.add, color: Colors.black),
          label: const Text('Add Batch', style: TextStyle(color: Colors.black)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.tealAccent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBatchList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        const Text('Added Batches', style: TextStyle(color: Colors.white70)),
        ..._batches.asMap().entries.map((entry) {
          final index = entry.key;
          final batch = entry.value;
          return ListTile(
            title: Text(
              'Batch: ${batch['batchNumber']}',
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              'Qty: ${batch['quantity']} | Expiry: ${batch['expiryDate'] != null ? '${batch['expiryDate'].day}/${batch['expiryDate'].month}/${batch['expiryDate'].year}' : 'None'}',
              style: const TextStyle(color: Colors.white70),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.redAccent),
              onPressed: () => setState(() => _batches.removeAt(index)),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActionButton() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          colors: [Colors.tealAccent, Color(0xFF2E5A9C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: ElevatedButton(
        onPressed: _saveProduct,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: const Text(
          'Add Product',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}
