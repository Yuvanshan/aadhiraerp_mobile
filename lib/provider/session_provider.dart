import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:aadhira_erp/presentation/pages/welcome_page/welcome_page.dart';
import '../main.dart'; // To access navigatorKey

class SessionProvider extends ChangeNotifier {
  Timer? _timer;
  final Duration _timeout = const Duration(hours: 24);
  bool _isListening = false;

  // ✅ Add this state and getter
  bool _isLoggedIn = false;

  bool get isLoggedIn => _isLoggedIn;

  void login() {
    _isLoggedIn = true;
    notifyListeners();
    startTimer();
  }

  void logout() {
    _logout();
  }

  void startTimer() {
    _timer?.cancel();
    _timer = Timer(_timeout, _logout);
    _startListeningToUserActivity();
  }

  void _startListeningToUserActivity() {
    if (!_isListening) {
      WidgetsBinding.instance.pointerRouter.addGlobalRoute(_handleUserActivity);
      _isListening = true;
    }
  }

  void _stopListeningToUserActivity() {
    if (_isListening) {
      WidgetsBinding.instance.pointerRouter
          .removeGlobalRoute(_handleUserActivity);
      _isListening = false;
    }
  }

  void _handleUserActivity(PointerEvent event) {
    if (event is PointerDownEvent) {
      resetTimer();
    }
  }

  void resetTimer() {
    _timer?.cancel();
    startTimer();
  }

  void _logout() {
    _isLoggedIn = false;
    notifyListeners(); // Update UI
    _timer?.cancel();
    _stopListeningToUserActivity();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const WelcomePage()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopListeningToUserActivity();
    super.dispose();
  }
}
