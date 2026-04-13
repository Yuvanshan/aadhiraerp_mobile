import 'package:flutter/material.dart';
import 'package:aadhira_erp/presentation/pages/product_page/product_list_page.dart';
import 'package:aadhira_erp/presentation/pages/supplier/supplier_list_page.dart'; // Added import for ProductListPage
import 'package:provider/provider.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:drift/drift.dart' as drift;
import 'dart:ui'; // Import SupplierProvider

class CategoryAddPage extends StatefulWidget {
  const CategoryAddPage({super.key});

  @override
  _CategoryAddPageState createState() => _CategoryAddPageState();
}

class _CategoryAddPageState extends State<CategoryAddPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _detailsController = TextEditingController();
  int? _selectedSupplierId;

  @override
  void dispose() {
    _nameController.dispose();
    _detailsController.dispose();
    super.dispose();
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
        if (isSuccess) {
          // Navigate to ProductListPage after successful category addition
          Navigator.pop(context);
        }
      }
    });
  }

  Future<void> _saveCategory() async {
    if (_formKey.currentState!.validate()) {
      if (_selectedSupplierId == null) {
        _showCustomPopup('❌ Please select a supplier', isSuccess: false);
        return;
      }
      try {
        final category = CategoriesCompanion(
          name: drift.Value(_nameController.text),
          details: drift.Value(_detailsController.text),
          supplierId: drift.Value(_selectedSupplierId!),
        );
        final db = Provider.of<AppDatabase>(context, listen: false);
        await db.into(db.categories).insert(category);
        _showCustomPopup('✅ Category added successfully!');
      } catch (e) {
        _showCustomPopup('❌ Error: ${e.toString()}', isSuccess: false);
      }
    }
  }

  Widget _buildInputField(
    String label,
    TextEditingController controller, {
    String? hint,
    String? Function(String?)? validator,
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
      ),
    );
  }

  Widget _buildSupplierDropdown(SupplierProvider supplierProvider) {
    return DropdownButtonFormField<int>(
      value: _selectedSupplierId,
      dropdownColor: const Color(0xFF1A3C78),
      style: const TextStyle(color: Colors.white70),
      decoration: InputDecoration(
        labelText: 'Supplier',
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: const TextStyle(color: Colors.white70),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.tealAccent),
        ),
      ),
      items: supplierProvider.suppliers.map((supplier) {
        return DropdownMenuItem(
          value: supplier.id,
          child: Text(
            supplier.name,
            style: const TextStyle(color: Colors.white70),
          ),
        );
      }).toList(),
      onChanged: (value) => setState(() => _selectedSupplierId = value),
      validator: (value) => value == null ? 'Required' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final database = Provider.of<AppDatabase>(context, listen: false);

    return ChangeNotifierProvider(
      create: (_) => SupplierProvider(database),
      child: Consumer<SupplierProvider>(
        builder: (context, supplierProvider, _) {
          return Scaffold(
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0A1A3C),
                    Color(0xFF1A3C78),
                    Color(0xFF2E5A9C),
                  ],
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
                          child: Form(
                            key: _formKey,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Add New Category',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 30),
                                _buildInputField(
                                  'Category Name',
                                  _nameController,
                                  validator: (value) =>
                                      value!.isEmpty ? 'Required' : null,
                                ),
                                _buildInputField(
                                  'Details',
                                  _detailsController,
                                  hint: 'Optional category description',
                                ),
                                _buildSupplierDropdown(supplierProvider),
                                const SizedBox(height: 30),
                                Container(
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(15),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Colors.tealAccent,
                                        Color(0xFF2E5A9C),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  child: ElevatedButton(
                                    onPressed: _saveCategory,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                    child: const Text(
                                      'Add Category',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
