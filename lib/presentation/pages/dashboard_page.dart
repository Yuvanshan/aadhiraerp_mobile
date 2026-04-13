import 'package:flutter/material.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('POS Dashboard')),
      body: Center(
        child: Text(
          'Welcome to the POS Dashboard!',
          style: TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}
