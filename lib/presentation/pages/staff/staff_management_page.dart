import 'package:flutter/material.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: StaffManagementPage(),
    );
  }
}

class StaffManagementPage extends StatefulWidget {
  @override
  _StaffManagementPageState createState() => _StaffManagementPageState();
}

class _StaffManagementPageState extends State<StaffManagementPage> {
  List<Map<String, String>> staffList = [
    {
      'name': 'Priya',
      'position': 'Cashier',
      'id': 'CA01',
      'phone': '+94 774654581',
      'address': '5th ward, Vaharai',
      'email': 'priya@gmail.com'
    },
    {
      'name': 'Yuvan',
      'position': 'Cashier',
      'id': 'CA02',
      'phone': '+94 712345678',
      'address': '6th ward, Vaharai',
      'email': 'yuvan@gmail.com'
    },
    {
      'name': 'Vinojan',
      'position': 'Data Entry Operator',
      'id': 'DE01',
      'phone': '+94 765432109',
      'address': '7th ward, Vaharai',
      'email': 'vinojan@gmail.com'
    },
    {
      'name': 'Sajith',
      'position': 'Data Entry Operator',
      'id': 'DE02',
      'phone': '+94 789456123',
      'address': '8th ward, Vaharai',
      'email': 'sajith@gmail.com'
    },
  ];

  final TextEditingController _staffIdController = TextEditingController();
  final TextEditingController _staffNameController = TextEditingController();
  final TextEditingController _positionController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  void _showStaffDetails(Map<String, String> staff) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(staff['name']!),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ID: ${staff['id']}'),
              Text('Name: ${staff['name']}'),
              Text('Position: ${staff['position']}'),
              Text('Phone: ${staff['phone']}'),
              Text('Address: ${staff['address']}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Icon(Icons.edit),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Icon(Icons.delete),
            ),
          ],
        );
      },
    );
  }

  void _showAddStaffDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Add New Staff'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _staffIdController,
                  decoration: InputDecoration(
                      labelText: 'Staff ID', hintText: 'Example: CA01'),
                ),
                TextField(
                  controller: _staffNameController,
                  decoration: InputDecoration(
                      labelText: 'Staff Name',
                      hintText: 'Example: Sajithan Eramparamoorthy'),
                ),
                TextField(
                  controller: _positionController,
                  decoration: InputDecoration(
                      labelText: 'Position', hintText: 'Example: Cashier'),
                ),
                TextField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'Example: +94 76 898 9970'),
                ),
                TextField(
                  controller: _addressController,
                  decoration: InputDecoration(
                      labelText: 'Address',
                      hintText: 'Example: No95/15, Kanniaya Road, Trincomalee'),
                ),
                TextField(
                  controller: _emailController,
                  decoration: InputDecoration(
                      labelText: 'Email',
                      hintText: 'Example: sajith@gmail.com'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  staffList.add({
                    'name': _staffNameController.text,
                    'position': _positionController.text,
                    'id': _staffIdController.text,
                    'phone': _phoneController.text,
                    'address': _addressController.text,
                    'email': _emailController.text,
                  });
                  _staffIdController.clear();
                  _staffNameController.clear();
                  _positionController.clear();
                  _phoneController.clear();
                  _addressController.clear();
                  _emailController.clear();
                });
                Navigator.pop(context);
              },
              child: Text('Add Now'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Staff Details'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: staffList.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(staffList[index]['name']!),
                  subtitle: Text(staffList[index]['position']!),
                  trailing: Icon(Icons.chevron_right),
                  onTap: () => _showStaffDetails(staffList[index]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: ElevatedButton.icon(
              onPressed: _showAddStaffDialog,
              icon: Icon(Icons.person_add),
              label: Text('Add New'),
            ),
          ),
        ],
      ),
    );
  }
}
