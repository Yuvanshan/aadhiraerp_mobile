import 'package:flutter/material.dart';
import 'package:aadhira_erp/data/database.dart';
import 'package:aadhira_erp/provider/counter_provider.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/main_screen.dart';
import 'package:aadhira_erp/presentation/pages/welcome_page/welcome_page.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:provider/provider.dart';
import 'provider/session_provider.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CounterProvider()),
        ChangeNotifierProvider(create: (_) => SessionProvider()),
        ChangeNotifierProvider(create: (_) => CurrencyProvider()),
        Provider(create: (_) => AppDatabase(), dispose: (_, db) => db.close()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      home: Consumer<SessionProvider>(
        builder: (context, session, _) {
          return session.isLoggedIn ? MainScreen() : WelcomePage();
        },
      ),
    );
  }
}
