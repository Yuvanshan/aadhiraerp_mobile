import 'dart:async';
import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/presentation/pages/barcode_generate/barcode_page.dart';
import 'package:aadhira_erp/presentation/pages/currency/currency_setting_page.dart';
import 'package:aadhira_erp/presentation/pages/help_page/help_page.dart';
import 'package:aadhira_erp/presentation/pages/purchase/purchase_return_page.dart';
import 'package:aadhira_erp/presentation/pages/purchase_entry/purchasing_screen.dart';
import 'package:aadhira_erp/presentation/pages/sales%20returm/sales_return_page.dart';
import 'package:aadhira_erp/presentation/pages/staff/staff_management_page.dart';
import 'package:aadhira_erp/presentation/pages/supplier/supplier_list_page.dart';
import 'package:intl/intl.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/counter_page.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/more_page.dart';
import 'package:aadhira_erp/presentation/pages/reports/reports_page.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/today_page.dart';
import 'package:aadhira_erp/presentation/pages/product_page/product_list_page.dart';
import 'package:aadhira_erp/presentation/pages/customers/customer_detail.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../widgets/bottom_nav_bar.dart';
import '../widgets/header_bar.dart';
import 'package:aadhira_erp/presentation/pages/printer_setup/printer_setup_page.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 2;
  bool _showCustomerDetails = false;
  String _currentDateTime =
      DateFormat('EEEE, MMMM dd, yyyy, hh:mm a').format(DateTime.now()) +
      ' +0530';
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  final List<Widget> _pages = [
    ReportsPage(),
    TodayPage(),
    CounterPage(),
    ProductListPage(),
    MorePage(),
  ];

  void _onMenuPressed() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _updateDateTime() {
    setState(() {
      _currentDateTime =
          DateFormat('EEEE, MMMM dd, yyyy, hh:mm a').format(DateTime.now()) +
          ' +0530';
    });
  }

  @override
  void initState() {
    super.initState();
    Timer.periodic(const Duration(minutes: 1), (timer) => _updateDateTime());
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = Color(0xFF1A3C78);

    // Ensure _currentIndex is always valid
    if (_currentIndex < 0 || _currentIndex >= _pages.length) {
      _currentIndex = 0;
    }
    return Scaffold(
      key: _scaffoldKey,
      drawer: Drawer(
        backgroundColor: primaryColor,
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.only(
                top: 50,
                left: 16,
                right: 16,
                bottom: 12,
              ),
              color: primaryColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/icons/pos_icon.png', // Replace with your icon
                        width: 24,
                        height: 24,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Aadhira ERP",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Spacer(),
                      Image.asset(
                        'assets/images/imss_logo.png', // Replace with your logo
                        width: 40,
                        height: 40,
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    "v 1.0.0",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  SizedBox(height: 16),
                  Text(
                    "YMPV Stores",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: DropdownButton<String>(
                      value: "Branch 1",
                      isExpanded: true,
                      dropdownColor: primaryColor,
                      iconEnabledColor: Colors.white,
                      underline: SizedBox(),
                      style: TextStyle(color: Colors.white),
                      items: ["Branch 1", "Branch 2"].map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(
                            value,
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        // handle branch change
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildDrawerItem(Icons.point_of_sale, "Counter", () {
                    setState(() => _currentIndex = 2);
                    Navigator.pop(context);
                  }),
                  _buildDrawerItem(Icons.history, "Transaction History", () {
                    setState(() => _currentIndex = 4);
                    Navigator.pop(context);
                  }),
                  _buildDrawerItem(Icons.bar_chart, "Sales Report", () {
                    setState(() => _currentIndex = 0);
                    Navigator.pop(context);
                  }),
                  _buildDrawerItem(Icons.inventory, "Inventory Management", () {
                    setState(() => _currentIndex = 3);
                    Navigator.pop(context);
                  }),
                  _buildDrawerItem(Icons.undo, "Sales Return", () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SalesReturnPage(),
                      ),
                    );
                  }),
                  _buildDrawerItem(
                    Icons.local_shipping,
                    "Supplier Details",
                    () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => SupplierPage()),
                      );
                    },
                  ),
                  _buildDrawerItem(Icons.add_box, "Purchase Entry", () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PurchasingScreen(),
                      ),
                    );
                  }),
                  _buildDrawerItem(Icons.replay, "Purchase Return", () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PurchaseReturnPage(),
                      ),
                    );
                  }),
                  _buildDrawerItem(Icons.receipt_long, "Purchase Report", () {
                    // Implement navigation
                  }),
                  _buildDrawerItem(
                    Icons.barcode_reader,
                    "Barcode Generate",
                    () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BarcodePage(database: AppDatabase()),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(Icons.people, "Customer Details", () {
                    setState(() {
                      _showCustomerDetails = true;
                    });
                    Navigator.pop(context);
                  }),
                  _buildDrawerItem(Icons.person_outline, "Profile", () {
                    // Implement navigation
                  }),
                  _buildDrawerItem(
                    Icons.manage_accounts,
                    "Staff Management",
                    () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StaffManagementPage(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerItem(Icons.help_outline, "Help Centre", () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => HelpPage()),
                    );
                  }),
                  _buildDrawerItem(Icons.print, "Printer Setup", () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => PrinterSetupPage(),
                      ),
                    );
                  }),
                  _buildDrawerItem(Icons.attach_money, "Currency Setting", () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CurrencySettingPage(),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  Divider(color: Colors.white30),
                  Text(
                    "© 2025 All Right Reserved | Aadhira ERP",
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: primaryColor,
                        side: BorderSide.none,
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        // TODO: Implement logout
                      },
                      child: Text("Logout"),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
              child: Builder(
                builder: (context) => HeaderBar(onMenuPressed: _onMenuPressed),
              ),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: _showCustomerDetails
                  ? CustomerDetailPage()
                  : _pages[_currentIndex.clamp(0, _pages.length - 1)],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
          child: BottomNavBar(
            currentIndex: _currentIndex.clamp(0, _pages.length - 1),
            onTap: (index) => setState(() {
              _currentIndex = index;
              _showCustomerDetails = false;
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: Colors.white),
      title: Text(title, style: TextStyle(color: Colors.white)),
      onTap: onTap,
    );
  }
}
