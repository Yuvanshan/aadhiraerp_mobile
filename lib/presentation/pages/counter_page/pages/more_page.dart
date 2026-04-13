import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/presentation/pages/income_and_expences/income_expense_page.dart';
import 'package:provider/provider.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';

class MorePage extends StatefulWidget {
  @override
  _MorePageState createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  final Color tileColor = Color(0xFF0C1E40); // Dark navy blue
  final Color textColor = Colors.white;
  late AppDatabase _database;

  @override
  void initState() {
    super.initState();
    _database = AppDatabase();
  }

  @override
  void dispose() {
    _database.close();
    super.dispose();
  }

  Future<Map<String, dynamic>> _fetchDashboardData(BuildContext context) async {
    final currencyProvider = Provider.of<CurrencyProvider>(
      context,
      listen: false,
    );

    // Fetch total items (products count)
    final products = await _database.getAllProducts();
    final itemCount = products.length.toString();

    // Fetch low stock items (where totalQty <= alertQty)
    final lowStockCount = products
        .where((p) => p.totalQty <= p.alertQty)
        .length
        .toString();

    // Fetch stock value at cost price (purchasedPrice * totalQty)
    double stockValueCost = 0.0;
    for (var product in products) {
      stockValueCost += product.purchasedPrice * product.totalQty;
    }
    final stockValueCostFormatted = currencyProvider.formatCurrency(
      stockValueCost,
    );

    // Fetch stock value at selling price (sellingPrice * totalQty)
    double stockValueSelling = 0.0;
    for (var product in products) {
      stockValueSelling += product.sellingPrice * product.totalQty;
    }
    final stockValueSellingFormatted = currencyProvider.formatCurrency(
      stockValueSelling,
    );

    // Fetch total customers
    final customers = await _database.getAllCustomers();
    final customerCount = customers.length.toString();

    // Fetch due customers (customers with pending bills)
    final pendingBills = await _database.getPendingBills();
    final dueCustomerCount = pendingBills.length
        .toString(); // Simplified, assuming each pending bill corresponds to a customer

    // Fetch today's expense and income (total sales for today)
    final todaySales = await _database.getTotalSalesByDateRange(
      DateTime.now(),
      DateTime.now(),
    );
    final todaySalesFormatted = currencyProvider.formatCurrency(todaySales);

    // Fetch staff and partners (users count)
    final users = await _database.getAllUsers();
    final userCount = users.length.toString();

    return {
      'itemCount': itemCount,
      'lowStockCount': lowStockCount,
      'stockValueCost': stockValueCostFormatted,
      'stockValueSelling': stockValueSellingFormatted,
      'customerCount': customerCount,
      'dueCustomerCount': dueCustomerCount,
      'todaySales': todaySalesFormatted,
      'userCount': userCount,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, child) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: FutureBuilder<Map<String, dynamic>>(
                future: _fetchDashboardData(context),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error loading data',
                        style: TextStyle(color: Colors.red),
                      ),
                    );
                  } else if (!snapshot.hasData) {
                    return Center(
                      child: Text(
                        'No data available',
                        style: TextStyle(color: Colors.black),
                      ),
                    );
                  }

                  final data = snapshot.data!;
                  return GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.4,
                    children: [
                      buildTile(
                        context,
                        data['itemCount'],
                        "Items and SubItems",
                        null,
                      ),
                      buildTile(
                        context,
                        data['lowStockCount'],
                        "Low Stocks",
                        null,
                      ),
                      buildTile(
                        context,
                        data['stockValueCost'],
                        "Stock Value\nCost Price",
                        null,
                      ),
                      buildTile(
                        context,
                        data['todaySales'],
                        "Expense-\nIncome",
                        () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => IncomeExpensePage(),
                            ),
                          );
                        },
                      ),
                      buildTile(
                        context,
                        data['customerCount'],
                        "All Customers",
                        null,
                      ),
                      buildTile(
                        context,
                        data['stockValueSelling'],
                        "Stock Value\nSelling Price",
                        null,
                      ),
                      buildTile(
                        context,
                        data['dueCustomerCount'],
                        "Due Customers",
                        null,
                      ),
                      buildTile(
                        context,
                        data['userCount'],
                        "Staff and\nPartners",
                        null,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildTile(
    BuildContext context,
    String value,
    String label,
    VoidCallback? onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: tileColor,
          borderRadius: BorderRadius.circular(10),
        ),
        padding: EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: textColor),
            ),
          ],
        ),
      ),
    );
  }
}
