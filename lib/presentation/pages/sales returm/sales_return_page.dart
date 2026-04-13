import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:provider/provider.dart';

class SalesReturnPage extends StatefulWidget {
  const SalesReturnPage({Key? key}) : super(key: key);

  @override
  State<SalesReturnPage> createState() => _SalesReturnPageState();
}

class _SalesReturnPageState extends State<SalesReturnPage> {
  final TextEditingController _billNoController = TextEditingController();
  List<BillItemWithProduct> _billItems = [];
  List<int> _selectedItemIds = [];
  bool _loading = false;
  String? _error;
  List<Bill> _availableBills = [];
  String? _selectedBillNo;

  @override
  void initState() {
    super.initState();
    _billNoController.addListener(_onBillNoChanged);
    _fetchAllBills();
  }

  @override
  void dispose() {
    _billNoController.removeListener(_onBillNoChanged);
    _billNoController.dispose();
    super.dispose();
  }

  void _onBillNoChanged() {
    setState(() {
      _selectedBillNo = null;
      _billItems = [];
      _selectedItemIds.clear();
    });
    if (_billNoController.text.isNotEmpty) {
      _fetchMatchingBills();
    }
  }

  void _fetchAllBills() async {
    final db = Provider.of<AppDatabase>(context, listen: false);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final bills = await db.getBillsByDateRange(
        DateTime(2000),
        DateTime.now().add(const Duration(days: 1)),
      );
      setState(() {
        _availableBills = bills;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Failed to fetch bills.";
        _loading = false;
      });
    }
  }

  void _fetchMatchingBills() async {
    final billNo = _billNoController.text.trim().toLowerCase();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final bills = await Provider.of<AppDatabase>(context, listen: false)
          .getBillsByDateRange(
        DateTime(2000),
        DateTime.now().add(const Duration(days: 1)),
      );
      setState(() {
        _availableBills = bills
            .where((bill) => bill.billNo.toLowerCase().contains(billNo))
            .toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Failed to fetch bills.";
        _loading = false;
      });
    }
  }

  void _fetchBillItems(String billNo) async {
    final db = Provider.of<AppDatabase>(context, listen: false);

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final items = await db.getBillItemsWithProductsByDateRange(
        DateTime(2000),
        DateTime.now().add(const Duration(days: 1)),
      );

      setState(() {
        _billItems = items.where((e) => e.billItem.billNo == billNo).toList();
        _selectedBillNo = billNo;
        if (_billItems.isEmpty) {
          _error = "No items found for this Bill No.";
        }
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Failed to fetch bill items.";
        _loading = false;
      });
    }
  }

  void _returnSelectedItems() async {
    if (_selectedItemIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Please select at least one item to return.")),
      );
      return;
    }

    final db = Provider.of<AppDatabase>(context, listen: false);

    try {
      for (var item in _billItems) {
        if (_selectedItemIds.contains(item.billItem.id)) {
          // Increase product stock (reverse the original quantity sold)
          await db.updateProductStock(item.product.id, -item.billItem.quantity);
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Selected items returned successfully.")),
      );

      setState(() {
        _selectedItemIds.clear();
        _billNoController.clear();
        _billItems = [];
        _selectedBillNo = null;
        _fetchAllBills();
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to return products: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sales Return")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Autocomplete<String>(
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text.isEmpty) {
                  return const Iterable<String>.empty();
                }
                return _availableBills.map((bill) => bill.billNo).where(
                    (billNo) => billNo
                        .toLowerCase()
                        .contains(textEditingValue.text.toLowerCase()));
              },
              onSelected: (String selection) {
                _billNoController.text = selection;
                _fetchBillItems(selection);
              },
              fieldViewBuilder: (
                BuildContext context,
                TextEditingController textEditingController,
                FocusNode focusNode,
                VoidCallback onFieldSubmitted,
              ) {
                return TextField(
                  controller: _billNoController,
                  focusNode: focusNode,
                  decoration: InputDecoration(
                    labelText: "Enter Bill No",
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () {
                        if (_billNoController.text.isNotEmpty) {
                          _fetchBillItems(_billNoController.text);
                        }
                      },
                    ),
                  ),
                  onSubmitted: (_) {
                    if (_billNoController.text.isNotEmpty) {
                      _fetchBillItems(_billNoController.text);
                    }
                  },
                );
              },
            ),
            const SizedBox(height: 10),
            if (_loading) const CircularProgressIndicator(),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            if (_billItems.isNotEmpty) Expanded(child: _buildBillItemsList()),
            if (_billItems.isNotEmpty)
              ElevatedButton(
                onPressed: _returnSelectedItems,
                child: const Text("Return Product"),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBillItemsList() {
    return ListView.builder(
      itemCount: _billItems.length,
      itemBuilder: (context, index) {
        final item = _billItems[index];
        final isSelected = _selectedItemIds.contains(item.billItem.id);

        return CheckboxListTile(
          value: isSelected,
          onChanged: (bool? selected) {
            setState(() {
              if (selected == true) {
                _selectedItemIds.add(item.billItem.id);
              } else {
                _selectedItemIds.remove(item.billItem.id);
              }
            });
          },
          title: Text(item.product.name),
          subtitle: Text(
              "Qty: ${item.billItem.quantity}, Price: ${item.billItem.unitPrice.toStringAsFixed(2)}"),
        );
      },
    );
  }
}
