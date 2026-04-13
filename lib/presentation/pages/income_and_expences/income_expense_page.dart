import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: IncomeExpensePage(),
    );
  }
}

class IncomeExpensePage extends StatefulWidget {
  @override
  _IncomeExpensePageState createState() => _IncomeExpensePageState();
}

class _IncomeExpensePageState extends State<IncomeExpensePage> {
  int balance = 100; // Initial balance in LKR
  List<String> expenseCategories = ['Tax', 'Travel', 'Fuel', 'Bill'];
  List<String> incomeCategories = ['Salary', 'Profit', 'Sales'];
  String? selectedCategory;
  TextEditingController categoryController = TextEditingController();

  void _addCategory(String type) {
    if (categoryController.text.isNotEmpty) {
      setState(() {
        if (type == 'Expense') {
          expenseCategories.add(categoryController.text);
        } else {
          incomeCategories.add(categoryController.text);
        }
        categoryController.clear();
      });
    }
  }

  void _showAddCategoryDialog(BuildContext context, String type) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
              'Enter ${type == 'Expense' ? 'Expense' : 'Income'} Category Name'),
          content: TextField(
            controller: categoryController,
            decoration: InputDecoration(hintText: 'Category Name'),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Close'),
            ),
            TextButton(
              onPressed: () {
                _addCategory(type);
                Navigator.pop(context);
              },
              child: Text('Add'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          bottom: TabBar(
            tabs: [
              Tab(text: 'Expense'),
              Tab(text: 'Income'),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.balance),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BalancePage(balance),
                  ),
                );
              },
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _buildCategoryList('Expense', expenseCategories),
            _buildCategoryList('Income', incomeCategories),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryList(String type, List<String> categories) {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: categories.length,
            itemBuilder: (context, index) {
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      type == 'Expense' ? Colors.red : Colors.green,
                  child: Text(categories[index][0]),
                ),
                title: Text(categories[index]),
                onTap: () {
                  setState(() {
                    selectedCategory = categories[index];
                  });
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: ElevatedButton(
            onPressed: () => _showAddCategoryDialog(context, type),
            child: Text('Add +'),
          ),
        ),
      ],
    );
  }
}

class BalancePage extends StatelessWidget {
  final int balance;

  BalancePage(this.balance);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Balance LKR $balance'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Balance: LKR $balance', style: TextStyle(fontSize: 24)),
            SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text('Expense'),
                ),
                SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text('Income'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
