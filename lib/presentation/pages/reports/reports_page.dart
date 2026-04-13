import 'package:flutter/material.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/today_page.dart';
import 'package:intl/intl.dart';
import 'package:aadhira_erp/data/database.dart';

class ReportsPage extends StatefulWidget {
  @override
  _ReportsPageState createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime? startDate;
  DateTime? endDate;

  final DateFormat formatter = DateFormat('yyyy-MM-dd');
  final Color primaryColor = Color(0xFF1A3C78);

  void _selectDateRange(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          isStart ? (startDate ?? DateTime.now()) : (endDate ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = DateTime(picked.year, picked.month, picked.day);
        } else {
          endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
        }
      });
    }
  }

  void _setRange(DateTime start, DateTime end) {
    setState(() {
      startDate = start;
      endDate = end;
    });
  }

  void _applyQuickFilter(String filter) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime start;
    DateTime end;

    switch (filter) {
      case 'Today':
        start = today;
        end = DateTime(today.year, today.month, today.day, 23, 59, 59);
        break;
      case 'Yesterday':
        start = today.subtract(Duration(days: 1));
        end = DateTime(today.year, today.month, today.day - 1, 23, 59, 59);
        break;
      case 'This Week':
        start = today.subtract(Duration(days: now.weekday - 1));
        end = DateTime(today.year, today.month, today.day, 23, 59, 59);
        break;
      case 'Last Week':
        final lastMonday = today.subtract(Duration(days: now.weekday + 6));
        start = lastMonday;
        end = DateTime(
            lastMonday.year, lastMonday.month, lastMonday.day + 6, 23, 59, 59);
        break;
      case 'This Month':
        start = DateTime(now.year, now.month, 1);
        end = DateTime(today.year, today.month, today.day, 23, 59, 59);
        break;
      case 'Last Month':
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        start = lastMonth;
        end = DateTime(now.year, now.month - 1,
            DateTime(now.year, now.month, 0).day, 23, 59, 59);
        break;
      case 'This Year':
        start = DateTime(now.year, 1, 1);
        end = DateTime(today.year, today.month, today.day, 23, 59, 59);
        break;
      case 'Last Year':
        start = DateTime(now.year - 1, 1, 1);
        end = DateTime(now.year - 1, 12, 31, 23, 59, 59);
        break;
      default:
        return;
    }

    _setRange(start, end);
  }

  void _showReports() {
    if (startDate != null && endDate != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ReportsResultPage(
            startDate: startDate!,
            endDate: endDate!,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select a valid date range.')),
      );
    }
  }

  Widget _dateSelector(String label, DateTime? value, bool isStart) {
    return GestureDetector(
      onTap: () => _selectDateRange(context, isStart),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Text(
          value == null ? label : formatter.format(value),
          style: TextStyle(
            color: primaryColor,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _quickFilterButton(String label) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width / 2) - 24,
      child: ElevatedButton(
        onPressed: () => _applyQuickFilter(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          padding: EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 14, color: Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: Text('Filter By Date', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        automaticallyImplyLeading: false, // Remove close button
      ),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: 12),
              Text(
                "Select Date Range",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 10),
              _dateSelector("Start Date", startDate, true),
              _dateSelector("End Date", endDate, false),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: _showReports,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
                child:
                    Text("Show Reports", style: TextStyle(color: Colors.white)),
              ),
              SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _quickFilterButton("Today"),
                  _quickFilterButton("Yesterday"),
                  _quickFilterButton("This Week"),
                  _quickFilterButton("Last Week"),
                  _quickFilterButton("This Month"),
                  _quickFilterButton("Last Month"),
                  _quickFilterButton("This Year"),
                  _quickFilterButton("Last Year"),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ReportsResultPage extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;

  const ReportsResultPage({
    super.key,
    required this.startDate,
    required this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    final db = AppDatabase();
    final formatter = DateFormat('yyyy-MM-dd');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A3C78),
        title: Text(
          'Sales from ${formatter.format(startDate)} to ${formatter.format(endDate)}',
          style: TextStyle(color: Colors.white),
        ),
        automaticallyImplyLeading: false, // Remove back button
      ),
      body: FutureBuilder<List<Bill>>(
        future: db.getBillsByDateRange(startDate, endDate),
        builder: (context, billSnapshot) {
          if (billSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (billSnapshot.hasError) {
            return Center(child: Text('Error: ${billSnapshot.error}'));
          } else if (!billSnapshot.hasData || billSnapshot.data!.isEmpty) {
            return const Center(child: Text('No bills found for this period.'));
          }

          final bills = billSnapshot.data!;

          return FutureBuilder<double>(
            future: db.getTotalSalesByDateRange(startDate, endDate),
            builder: (context, totalSalesSnapshot) {
              if (totalSalesSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final totalSales = totalSalesSnapshot.data ?? 0.0;

              return FutureBuilder<List<BillItemWithProduct>>(
                future:
                    db.getBillItemsWithProductsByDateRange(startDate, endDate),
                builder: (context, billItemsSnapshot) {
                  if (billItemsSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  double costOfGoods = 0.0;
                  if (billItemsSnapshot.hasData) {
                    costOfGoods = billItemsSnapshot.data!.fold(
                        0.0,
                        (sum, item) =>
                            sum +
                            (item.product.purchasedPrice *
                                item.billItem.quantity));
                  }

                  final profit = totalSales - costOfGoods;
                  final profitPercentage =
                      costOfGoods > 0 ? (profit / costOfGoods * 100) : 0.0;

                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          elevation: 4,
                          margin: EdgeInsets.symmetric(vertical: 8.0),
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Sales: Rs. ${totalSales.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Cost of Goods: Rs. ${costOfGoods.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.red,
                                  ),
                                ),
                                Divider(height: 16),
                                Text(
                                  'Profit: Rs. ${profit.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.blue,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Profit Percentage: ${profitPercentage.toStringAsFixed(2)}%',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.purple,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: ListView.builder(
                            itemCount: bills.length,
                            itemBuilder: (context, index) {
                              final bill = bills[index];
                              return Card(
                                margin:
                                    const EdgeInsets.symmetric(vertical: 8.0),
                                child: ListTile(
                                  leading: const Icon(Icons.receipt_long),
                                  title: Text('Bill No: ${bill.billNo}'),
                                  subtitle: Text(
                                    '${bill.paidBy} by ${bill.userName}\nItems: ${bill.totalItems} • ${bill.billDateTime.toLocal()}',
                                  ),
                                  trailing: Text(
                                    'Rs. ${bill.amount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            BillDetailsPage(bill: bill),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
