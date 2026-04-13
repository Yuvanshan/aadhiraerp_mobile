import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:drift/drift.dart' as drift;
import 'package:image_picker/image_picker.dart';
import 'package:aadhira_erp/presentation/pages/product_page/product_add_page.dart';
import 'package:aadhira_erp/presentation/pages/product_page/category_add_page.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as excel;
import 'dart:ui';
import 'package:flutter_isolate/flutter_isolate.dart';
import 'package:provider/provider.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  late Future<List<Product>> _productsFuture;
  final db = AppDatabase();

  @override
  void initState() {
    super.initState();
    _refreshProducts();
  }

  void _refreshProducts() {
    setState(() {
      _productsFuture = db.getAllProducts();
    });
  }

  void _showAddOptionPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A3C78),
        title: const Text(
          'Add New Item',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Would you like to add a Product or a Category?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProductAddPage()),
              );
              _refreshProducts();
            },
            child: const Text(
              'Product',
              style: TextStyle(color: Colors.tealAccent),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CategoryAddPage(),
                ),
              );
              _refreshProducts();
            },
            child: const Text(
              'Category',
              style: TextStyle(color: Colors.tealAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProductDialog(Product product) {
    showDialog(
      context: context,
      builder: (context) => ProductFormDialog(
        initialName: product.name,
        initialSellingPrice: product.sellingPrice,
        initialPurchasedPrice: product.purchasedPrice,
        initialProfitPercentage: product.profitPercentage,
        initialMrp: product.mrp,
        initialCategory: product.category,
        initialTotalQty: product.totalQty,
        initialAlertQty: product.alertQty,
        initialSellByUnit: product.sellByUnit,
        initialImagePath: product.imagePath,
        initialUseBatches: product.useBatches,
        onSave:
            (
              String name,
              double sellingPrice,
              double purchasedPrice,
              double profitPercentage,
              double mrp,
              String category,
              int totalQty,
              int alertQty,
              bool sellByUnit,
              String? imagePath,
              bool useBatches,
              List<BatchesCompanion> batches,
            ) async {
              await db
                  .update(db.products)
                  .replace(
                    ProductsCompanion(
                      id: drift.Value(product.id),
                      name: drift.Value(name),
                      sellingPrice: drift.Value(sellingPrice),
                      purchasedPrice: drift.Value(purchasedPrice),
                      profitPercentage: drift.Value(profitPercentage),
                      mrp: drift.Value(mrp),
                      category: drift.Value(category),
                      totalQty: drift.Value(totalQty),
                      alertQty: drift.Value(alertQty),
                      sellByUnit: drift.Value(sellByUnit),
                      imagePath: drift.Value(imagePath),
                      useBatches: drift.Value(useBatches),
                    ),
                  );
              if (useBatches) {
                await (db.delete(
                  db.batches,
                )..where((tbl) => tbl.productId.equals(product.id))).go();
                for (var batch in batches) {
                  await db
                      .into(db.batches)
                      .insert(
                        batch.copyWith(productId: drift.Value(product.id)),
                      );
                }
              }
              _refreshProducts();
            },
      ),
    );
  }

  Future<void> _deleteProduct(int productId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Delete Product',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this product?',
          style: TextStyle(color: Colors.white70),
        ),
        backgroundColor: const Color(0xFF1A3C78),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.tealAccent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete ?? false) {
      await db.deleteProduct(productId);
      _refreshProducts();
    }
  }

  Widget _buildProductImage(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.image, color: Colors.white54),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.file(
        File(imagePath),
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: Colors.white.withValues(alpha: 0.1),
          child: const Icon(Icons.broken_image, color: Colors.white54),
        ),
      ),
    );
  }

  Future<void> _importProducts() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null) {
        setState(() {
          _productsFuture = Future.value([]);
        });

        final filePath = result.files.single.path!;
        debugPrint('Importing Excel file: $filePath');
        final importResult = await _processExcelFileInIsolate(filePath);

        if (importResult['success'] == true) {
          _showCustomPopup(
            '✅ Imported ${importResult['count']} products successfully!',
          );
        } else {
          _showCustomPopup(
            '❌ Failed to import products: ${importResult['error'] ?? 'No valid products found'}',
            isSuccess: false,
          );
        }
        _refreshProducts();
      }
    } catch (e) {
      debugPrint('Import error: $e');
      _showCustomPopup('❌ Error importing products: $e', isSuccess: false);
      _refreshProducts();
    }
  }

  Future<Map<String, dynamic>> _processExcelFileInIsolate(
    String filePath,
  ) async {
    final receivePort = ReceivePort();
    final isolate = await FlutterIsolate.spawn(_excelProcessingIsolate, [
      filePath,
      receivePort.sendPort,
    ]);

    final completer = Completer<Map<String, dynamic>>();
    receivePort.listen(
      (message) {
        if (message is Map<String, dynamic>) {
          completer.complete(message);
        } else if (message is String) {
          completer.complete({'success': false, 'error': message});
        }
        receivePort.close();
        isolate.kill();
      },
      onError: (error) {
        completer.complete({'success': false, 'error': error.toString()});
        receivePort.close();
        isolate.kill();
      },
    );

    return completer.future;
  }

  static void _excelProcessingIsolate(List<dynamic> args) async {
    final filePath = args[0] as String;
    final sendPort = args[1] as SendPort;
    try {
      final db = AppDatabase();
      final file = File(filePath);
      final bytes = await file.readAsBytes();
      final excelData = excel.Excel.decodeBytes(bytes);
      final sheet = excelData.sheets.values.first;

      int insertedCount = 0;
      for (var i = 1; i < sheet.maxRows; i++) {
        var row = sheet.row(i);
        if (row.isEmpty) continue;

        String? name = row[0]?.value.toString();
        double? sellingPrice = double.tryParse(row[1]?.value.toString() ?? '');
        double? purchasedPrice = double.tryParse(
          row[2]?.value.toString() ?? '',
        );
        double? profitPercentage = double.tryParse(
          row[3]?.value.toString() ?? '',
        );
        double? mrp = double.tryParse(row[4]?.value.toString() ?? '');
        String? category = row[5]?.value.toString();
        int? totalQty = int.tryParse(row[6]?.value.toString() ?? '');
        int? alertQty = int.tryParse(row[7]?.value.toString() ?? '');
        bool sellByUnit =
            row[8]?.value.toString().toLowerCase() == 'true' ||
            row[8]?.value.toString() == '1';
        String? barcode = row[10]?.value.toString();
        DateTime? expiryDate = DateTime.tryParse(
          row[11]?.value.toString() ?? '',
        );
        int? expiryAlertDays = int.tryParse(row[12]?.value.toString() ?? '');
        bool useBatches =
            row[13]?.value.toString().toLowerCase() == 'true' ||
            row[13]?.value.toString() == '1';
        String? batchNumber = row[14]?.value.toString();
        int? batchQty = int.tryParse(row[15]?.value.toString() ?? '');

        if (name != null &&
            sellingPrice != null &&
            purchasedPrice != null &&
            profitPercentage != null &&
            mrp != null &&
            category != null &&
            totalQty != null &&
            alertQty != null) {
          try {
            final product = ProductsCompanion(
              name: drift.Value(name),
              sellingPrice: drift.Value(sellingPrice),
              purchasedPrice: drift.Value(purchasedPrice),
              profitPercentage: drift.Value(profitPercentage),
              mrp: drift.Value(mrp),
              category: drift.Value(category),
              totalQty: drift.Value(totalQty),
              alertQty: drift.Value(alertQty),
              sellByUnit: drift.Value(sellByUnit),
              imagePath: drift.Value(null),
              barcode: drift.Value(barcode),
              expiryDate: drift.Value(useBatches ? null : expiryDate),
              expiryAlertDays: drift.Value(useBatches ? null : expiryAlertDays),
              useBatches: drift.Value(useBatches),
            );

            final batches =
                useBatches && batchNumber != null && batchQty != null
                ? [
                    BatchesCompanion(
                      batchNumber: drift.Value(batchNumber),
                      quantity: drift.Value(batchQty),
                      expiryDate: drift.Value(expiryDate),
                      expiryAlertDays: drift.Value(expiryAlertDays),
                    ),
                  ]
                : <BatchesCompanion>[];

            await db.insertProduct(product, batches);
            insertedCount++;
          } catch (e) {
            debugPrint('Failed to insert product "$name": $e');
          }
        }
      }
      debugPrint('Inserted $insertedCount products in isolate');
      sendPort.send({'success': insertedCount > 0, 'count': insertedCount});
    } catch (e) {
      debugPrint('Isolate error: $e');
      sendPort.send('Error processing Excel: $e');
    }
  }

  Future<void> _downloadSampleExcel() async {
    try {
      var excelData = excel.Excel.createExcel();
      var sheet = excelData['Sheet1'];

      sheet.appendRow([
        excel.TextCellValue('Name'),
        excel.TextCellValue('Selling Price'),
        excel.TextCellValue('Purchased Price'),
        excel.TextCellValue('Profit Percentage'),
        excel.TextCellValue('MRP'),
        excel.TextCellValue('Category'),
        excel.TextCellValue('Total Quantity'),
        excel.TextCellValue('Alert Quantity'),
        excel.TextCellValue('Sell By Unit'),
        excel.TextCellValue('Barcode'),
        excel.TextCellValue('Expiry Date'),
        excel.TextCellValue('Expiry Alert Days'),
        excel.TextCellValue('Use Batches'),
        excel.TextCellValue('Batch Number'),
        excel.TextCellValue('Batch Quantity'),
      ]);

      sheet.appendRow([
        excel.TextCellValue('Sample Product'),
        excel.TextCellValue('10.00'),
        excel.TextCellValue('8.00'),
        excel.TextCellValue('25.00'),
        excel.TextCellValue('12.00'),
        excel.TextCellValue('Sample Category'),
        excel.TextCellValue('100'),
        excel.TextCellValue('10'),
        excel.TextCellValue('true'),
        excel.TextCellValue('123456789012'),
        excel.TextCellValue('2025-12-31'),
        excel.TextCellValue('30'),
        excel.TextCellValue('true'),
        excel.TextCellValue('BATCH001'),
        excel.TextCellValue('100'),
      ]);

      final excelBytes = excelData.encode();

      String? selectedDirectory = await FilePicker.platform.getDirectoryPath();
      if (selectedDirectory != null) {
        final path = '$selectedDirectory/sample_products.xlsx';
        final file = File(path);
        await file.writeAsBytes(excelBytes!);
        _showCustomPopup('✅ Sample Excel file saved to: $path');
      } else {
        _showCustomPopup('❌ Save location not selected', isSuccess: false);
      }
    } catch (e) {
      _showCustomPopup('❌ Error generating sample Excel: $e', isSuccess: false);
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
      }
    });
  }

  Widget _buildProductCard(Product product) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, _) {
        return Card(
          color: Colors.white.withValues(alpha: 0.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                SizedBox(
                  width: 80,
                  height: 80,
                  child: _buildProductImage(product.imagePath),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Category: ${product.category}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Stock: ${product.totalQty}',
                        style: const TextStyle(
                          color: Colors.tealAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        'Price: ${currencyProvider.formatCurrency(product.sellingPrice)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.tealAccent),
                      onPressed: () => _showEditProductDialog(product),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                      onPressed: () => _deleteProduct(product.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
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
              top: -size.width * 0.3,
              right: -size.width * 0.2,
              child: Container(
                width: size.width * 0.8,
                height: size.width * 0.8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.13),
                ),
              ),
            ),
            Column(
              children: [
                AppBar(
                  title: const Text(
                    'Items Management',
                    style: TextStyle(color: Colors.white),
                  ),
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.add, color: Colors.white),
                      onPressed: _showAddOptionPopup,
                    ),
                    IconButton(
                      icon: const Icon(Icons.file_upload, color: Colors.white),
                      onPressed: _importProducts,
                    ),
                    IconButton(
                      icon: const Icon(Icons.download, color: Colors.white),
                      onPressed: _downloadSampleExcel,
                    ),
                  ],
                ),
                Expanded(
                  child: FutureBuilder<List<Product>>(
                    future: _productsFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Colors.tealAccent,
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error: ${snapshot.error}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        );
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(
                          child: Text(
                            'No products found',
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      }
                      final products = snapshot.data!;
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: products.length,
                        itemBuilder: (context, index) {
                          final product = products[index];
                          return _buildProductCard(product);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProductFormDialog extends StatefulWidget {
  final String? initialName;
  final double? initialSellingPrice;
  final double? initialPurchasedPrice;
  final double? initialProfitPercentage;
  final double? initialMrp;
  final String? initialCategory;
  final int? initialTotalQty;
  final int? initialAlertQty;
  final bool? initialSellByUnit;
  final String? initialImagePath;
  final bool? initialUseBatches;
  final Function(
    String name,
    double sellingPrice,
    double purchasedPrice,
    double profitPercentage,
    double mrp,
    String category,
    int totalQty,
    int alertQty,
    bool sellByUnit,
    String? imagePath,
    bool useBatches,
    List<BatchesCompanion> batches,
  )
  onSave;

  const ProductFormDialog({
    super.key,
    this.initialName,
    this.initialSellingPrice,
    this.initialPurchasedPrice,
    this.initialProfitPercentage,
    this.initialMrp,
    this.initialCategory,
    this.initialTotalQty,
    this.initialAlertQty,
    this.initialSellByUnit,
    this.initialImagePath,
    this.initialUseBatches,
    required this.onSave,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sellingPriceController = TextEditingController();
  final _purchasedPriceController = TextEditingController();
  final _profitPercentageController = TextEditingController();
  final _mrpController = TextEditingController();
  final _categoryController = TextEditingController();
  final _totalQtyController = TextEditingController();
  final _alertQtyController = TextEditingController();
  final _batchNumberController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String? _imagePath;
  bool _sellByUnit = true;
  bool _useBatches = false;
  DateTime? _batchExpiryDate;
  int? _batchExpiryAlertDays;
  final List<Map<String, dynamic>> _batches = [];
  final db = AppDatabase();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialName ?? '';
    _sellingPriceController.text =
        widget.initialSellingPrice?.toStringAsFixed(2) ?? '';
    _purchasedPriceController.text =
        widget.initialPurchasedPrice?.toStringAsFixed(2) ?? '';
    _profitPercentageController.text =
        widget.initialProfitPercentage?.toStringAsFixed(2) ?? '';
    _mrpController.text = widget.initialMrp?.toStringAsFixed(2) ?? '';
    _categoryController.text = widget.initialCategory ?? '';
    _totalQtyController.text = widget.initialTotalQty?.toString() ?? '';
    _alertQtyController.text = widget.initialAlertQty?.toString() ?? '';
    _imagePath = widget.initialImagePath;
    _sellByUnit = widget.initialSellByUnit ?? true;
    _useBatches = widget.initialUseBatches ?? false;
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    if (widget.initialName != null) {
      final products = await db.getProductByName(widget.initialName!);
      if (products.isNotEmpty) {
        final batches = await db.getBatchesForProduct(products.first.id);
        setState(() {
          _batches.clear();
          _batches.addAll(
            batches.map(
              (batch) => {
                'batchNumber': batch.batchNumber,
                'quantity': batch.quantity,
                'expiryDate': batch.expiryDate,
                'expiryAlertDays': batch.expiryAlertDays,
              },
            ),
          );
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _imagePath = image.path);
    }
  }

  void _calculateProfit() {
    final sellingPrice = double.tryParse(_sellingPriceController.text) ?? 0;
    final purchasedPrice = double.tryParse(_purchasedPriceController.text) ?? 0;
    if (purchasedPrice <= 0 || sellingPrice < purchasedPrice) {
      _profitPercentageController.text = '0.00';
      return;
    }
    final profitPercentage =
        ((sellingPrice - purchasedPrice) / purchasedPrice * 100);
    _profitPercentageController.text = profitPercentage.toStringAsFixed(2);
  }

  void _addBatch() {
    final batchNumber = _batchNumberController.text;
    final quantity = int.tryParse(_totalQtyController.text) ?? 0;
    if (batchNumber.isEmpty || quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Batch number and quantity are required')),
      );
      return;
    }
    setState(() {
      _batches.add({
        'batchNumber': batchNumber,
        'quantity': quantity,
        'expiryDate': _batchExpiryDate,
        'expiryAlertDays': _batchExpiryAlertDays,
      });
      _batchNumberController.clear();
      _totalQtyController.clear();
      _batchExpiryDate = null;
      _batchExpiryAlertDays = null;
    });
  }

  Widget _buildImagePreview() {
    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: _imagePath == null
            ? const Center(
                child: Icon(Icons.add_photo_alternate, color: Colors.white54),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(File(_imagePath!), fit: BoxFit.cover),
              ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool isNumber = false,
    bool isInteger = false,
    Function(String)? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          prefixIcon: Icon(icon, color: Colors.white70),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 20,
          ),
        ),
        validator: (value) => _validateField(value, isNumber, isInteger),
        onChanged: onChanged,
      ),
    );
  }

  String? _validateField(String? value, bool isNumber, bool isInteger) {
    if (value == null || value.isEmpty) return 'This field is required';
    if (isNumber) {
      if (isInteger) {
        if (int.tryParse(value) == null) return 'Enter a valid integer';
      } else {
        if (double.tryParse(value) == null) return 'Enter a valid number';
      }
    }
    return null;
  }

  Widget _buildBatchFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTextField(_batchNumberController, 'Batch Number', Icons.numbers),
        _buildTextField(
          _totalQtyController,
          'Batch Quantity',
          Icons.inventory,
          isNumber: true,
          isInteger: true,
        ),
        Row(
          children: [
            Checkbox(
              value: _batchExpiryDate != null,
              activeColor: Colors.tealAccent,
              onChanged: (value) => setState(() {
                if (!value!) _batchExpiryDate = null;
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
                  if (date != null) setState(() => _batchExpiryDate = date);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Batch Expiry Date',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                  child: Text(
                    _batchExpiryDate == null
                        ? 'Select Date'
                        : '${_batchExpiryDate!.day}/${_batchExpiryDate!.month}/${_batchExpiryDate!.year}',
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
              value: _batchExpiryAlertDays != null,
              activeColor: Colors.tealAccent,
              onChanged: (value) => setState(() {
                if (value!) {
                  _batchExpiryAlertDays ??= 20;
                } else {
                  _batchExpiryAlertDays = null;
                }
              }),
            ),
            Expanded(
              child: TextFormField(
                enabled: _batchExpiryAlertDays != null,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Batch Expiry Alert',
                  labelStyle: TextStyle(color: Colors.white70),
                  hintText: 'Days before expiry',
                ),
                keyboardType: TextInputType.number,
                onChanged: (value) =>
                    _batchExpiryAlertDays = int.tryParse(value),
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
        if (_batches.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),
              const Text(
                'Added Batches',
                style: TextStyle(color: Colors.white70),
              ),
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
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A3C78), Color(0xFF2E5A9C)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Edit Product',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 20),
                _buildImagePreview(),
                const SizedBox(height: 20),
                _buildTextField(
                  _nameController,
                  'Product Name',
                  Icons.label,
                  onChanged: (_) => setState(() {}),
                ),
                _buildTextField(
                  _sellingPriceController,
                  'Selling Price',
                  Icons.attach_money,
                  isNumber: true,
                  onChanged: (_) => _calculateProfit(),
                ),
                _buildTextField(
                  _purchasedPriceController,
                  'Purchased Price',
                  Icons.shopping_cart,
                  isNumber: true,
                  onChanged: (_) => _calculateProfit(),
                ),
                _buildTextField(
                  _profitPercentageController,
                  'Profit %',
                  Icons.percent,
                  isNumber: true,
                  onChanged: null,
                ),
                _buildTextField(
                  _mrpController,
                  'MRP',
                  Icons.price_check,
                  isNumber: true,
                ),
                _buildTextField(
                  _categoryController,
                  'Category',
                  Icons.category,
                ),
                _buildTextField(
                  _totalQtyController,
                  'Total Quantity',
                  Icons.inventory,
                  isNumber: true,
                  isInteger: true,
                ),
                _buildTextField(
                  _alertQtyController,
                  'Alert Quantity',
                  Icons.warning,
                  isNumber: true,
                  isInteger: true,
                ),
                CheckboxListTile(
                  title: const Text(
                    'Sell By Unit',
                    style: TextStyle(color: Colors.white),
                  ),
                  value: _sellByUnit,
                  activeColor: Colors.tealAccent,
                  onChanged: (value) => setState(() {
                    _sellByUnit = value!;
                  }),
                ),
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
                if (_useBatches) _buildBatchFields(),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      final totalQty = int.tryParse(_totalQtyController.text);
                      final alertQty = int.tryParse(_alertQtyController.text);
                      final sellingPrice = double.tryParse(
                        _sellingPriceController.text,
                      );
                      final purchasedPrice = double.tryParse(
                        _purchasedPriceController.text,
                      );
                      final profitPercentage = double.tryParse(
                        _profitPercentageController.text,
                      );
                      final mrp = double.tryParse(_mrpController.text);

                      if (totalQty == null ||
                          alertQty == null ||
                          sellingPrice == null ||
                          purchasedPrice == null ||
                          profitPercentage == null ||
                          mrp == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Invalid number format'),
                          ),
                        );
                        return;
                      }

                      if (_useBatches) {
                        final batchTotalQty = _batches.fold<int>(
                          0,
                          (sum, batch) => sum + (batch['quantity'] as int),
                        );
                        if (batchTotalQty != totalQty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Total batch quantity must equal product total quantity',
                              ),
                            ),
                          );
                          return;
                        }
                      }

                      final batches = _useBatches
                          ? _batches.map((batch) {
                              return BatchesCompanion(
                                batchNumber: drift.Value(
                                  batch['batchNumber'] as String,
                                ),
                                quantity: drift.Value(batch['quantity'] as int),
                                expiryDate: drift.Value(
                                  batch['expiryDate'] as DateTime?,
                                ),
                                expiryAlertDays: drift.Value(
                                  batch['expiryAlertDays'] as int?,
                                ),
                              );
                            }).toList()
                          : <BatchesCompanion>[];

                      widget.onSave(
                        _nameController.text,
                        sellingPrice,
                        purchasedPrice,
                        profitPercentage,
                        mrp,
                        _categoryController.text,
                        totalQty,
                        alertQty,
                        _sellByUnit,
                        _imagePath,
                        _useBatches,
                        batches,
                      );
                      Navigator.of(context).pop();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.tealAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Save',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
