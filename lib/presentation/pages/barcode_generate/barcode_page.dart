import 'package:flutter/material.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:aadhira_erp/data/database.dart';

class BarcodePage extends StatefulWidget {
  final AppDatabase database;

  const BarcodePage({Key? key, required this.database}) : super(key: key);

  @override
  State<BarcodePage> createState() => _BarcodePageState();
}

class _BarcodePageState extends State<BarcodePage> {
  List<ProductWithBatches> _productWithBatches = [];
  ProductWithBatches? _selectedProduct;
  final TextEditingController _quantityController =
      TextEditingController(text: '1');
  List<String> _barcodesToGenerate = [];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final products = await widget.database.getProductsWithBatches();
    setState(() {
      // Filter products with valid Code128 barcodes
      _productWithBatches = products.where((pb) {
        final barcode = pb.product.barcode;
        return barcode != null &&
            barcode.isNotEmpty &&
            Barcode.code128().isValid(barcode);
      }).toList();
      if (_productWithBatches.isNotEmpty) {
        _selectedProduct = _productWithBatches[0];
      } else {
        _selectedProduct = null;
      }
    });
  }

  void _generateBarcodes() {
    final count = int.tryParse(_quantityController.text) ?? 1;
    final selected = _selectedProduct?.product;

    if (selected == null ||
        selected.barcode == null ||
        selected.barcode!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a valid product with a barcode.')),
      );
      return;
    }

    // Validate the barcode format
    final barcodeData = selected.barcode!;
    final isValid = Barcode.code128().isValid(barcodeData);

    if (!isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Invalid barcode data for Code128: "$barcodeData"')),
      );
      return;
    }

    setState(() {
      _barcodesToGenerate = List.filled(count, barcodeData);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Generate Barcodes')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButton<ProductWithBatches>(
              isExpanded: true,
              value: _selectedProduct,
              items: _productWithBatches.map((pb) {
                return DropdownMenuItem(
                  value: pb,
                  child: Text(pb.product.name),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedProduct = value;
                });
              },
              hint: Text(_productWithBatches.isEmpty
                  ? 'No products with valid barcodes'
                  : 'Select a product'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _quantityController,
              decoration: const InputDecoration(
                labelText: 'Number of Barcodes',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _generateBarcodes,
              child: const Text('Generate Barcode'),
            ),
            const SizedBox(height: 16),
            if (_barcodesToGenerate.isNotEmpty)
              Expanded(
                child: GridView.builder(
                  itemCount: _barcodesToGenerate.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.6,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemBuilder: (context, index) {
                    return Column(
                      children: [
                        SizedBox(
                          height: 100,
                          width: 100,
                          child: BarcodeWidget(
                            barcode: Barcode.code128(),
                            data: _barcodesToGenerate[index],
                            drawText: true,
                            errorBuilder: (context, error) => Center(
                              child: Text('Invalid barcode: $error'),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedProduct?.product.name ?? '',
                          style: const TextStyle(fontSize: 12),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
