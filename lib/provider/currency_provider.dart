import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class CurrencyProvider extends ChangeNotifier {
  String? _selectedCountry;
  String _currencyCode = '';
  final String _baseCurrency = 'LKR'; // Base currency for all amounts
  final Map<String, double> _exchangeRates = {
    // Exchange rates from LKR as of August 8, 2025 (approximate, derived from INR rates)
    '\$': 0.00335, // USD (0.012 / 3.58)
    '₹': 0.27933, // INR (1.0 / 3.58)
    'Rs': 1.0, // LKR (Sri Lanka)
    'A\$': 0.00503, // AUD (0.018 / 3.58)
    '৳': 0.39385, // BDT (1.41 / 3.58)
    '£': 0.00251, // GBP (0.009 / 3.58)
    'C\$': 0.00447, // CAD (0.016 / 3.58)
    '€': 0.00307, // EUR (0.011 / 3.58)
    '¥': 0.48883, // JPY (1.75 / 3.58)
    '₩': 4.54749, // KRW (16.28 / 3.58)
    '₽': 0.28771, // RUB (1.03 / 3.58)
    '﷼': 0.01257, // SAR (0.045 / 3.58)
    'Rp': 53.20670, // IDR (190.48 / 3.58)
    '฿': 0.11732, // THB (0.42 / 3.58)
    'RM': 0.01480, // MYR (0.053 / 3.58)
    '₫': 83.38268, // VND (298.51 / 3.58)
    '₱': 0.18994, // PHP (0.68 / 3.58)
    '₦': 5.30168, // NGN (18.98 / 3.58)
    'R\$': 0.01844, // BRL (0.066 / 3.58)
    'R': 0.06145, // ZAR (0.22 / 3.58)
    'S\$': 0.00447, // SGD (0.016 / 3.58)
    'NZ\$': 0.00559, // NZD (0.020 / 3.58)
    'CHF': 0.00279, // CHF (0.010 / 3.58)
    'kr': 0.03631, // SEK/NOK/DKK (0.13 / 3.58, approximate average)
    '₺': 0.11173, // TRY (0.40 / 3.58)
    'د.إ': 0.01229, // AED (0.044 / 3.58)
    'KD': 0.00101, // KWD (0.0036 / 3.58)
    'रू': 0.44693, // NPR (1.60 / 3.58)
  };

  String? get selectedCountry => _selectedCountry;
  String get currencyCode => _currencyCode;

  CurrencyProvider() {
    _loadCurrency();
  }

  Future<void> _loadCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    _selectedCountry = prefs.getString('selected_country');
    _currencyCode = prefs.getString('currency_code') ?? 'Rs'; // Default to LKR
    notifyListeners();
  }

  Future<void> setCurrency(String country, String currencyCode) async {
    _selectedCountry = country;
    _currencyCode = currencyCode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_country', country);
    await prefs.setString('currency_code', currencyCode);
    notifyListeners();
  }

  double convertAmount(double amountInBaseCurrency) {
    // Convert amount from LKR to target currency
    final rate =
        _exchangeRates[_currencyCode] ?? 1.0; // Fallback to 1.0 if not found
    return amountInBaseCurrency * rate;
  }

  String formatCurrency(double amountInBaseCurrency, {String? locale}) {
    // Convert amount and format with currency symbol
    final convertedAmount = convertAmount(amountInBaseCurrency);
    final currencyFormat = NumberFormat.currency(
      locale: locale ?? 'en_LK', // Default locale for Sri Lanka
      symbol: _currencyCode.isEmpty ? 'Rs' : _currencyCode,
      decimalDigits: _currencyCode == '¥' || _currencyCode == '₩' ? 0 : 2,
    );
    return currencyFormat.format(convertedAmount);
  }
}
