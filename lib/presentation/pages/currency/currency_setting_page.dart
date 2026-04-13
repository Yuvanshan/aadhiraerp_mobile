import 'package:flutter/material.dart';
import 'package:aadhira_erp/provider/currency_provider.dart';
import 'package:provider/provider.dart';

class CurrencySettingPage extends StatelessWidget {
  final Map<String, String> _countryCurrencyMap = {
    'United States': '\$',
    'India': '₹',
    'Sri Lanka': 'Rs',
    'Pakistan': 'Rs',
    'Australia': 'A\$',
    'Bangladesh': '৳',
    'United Kingdom': '£',
    'Canada': 'C\$',
    'European Union': '€',
    'Japan': '¥',
    'South Korea': '₩',
    'China': '¥',
    'Russia': '₽',
    'Saudi Arabia': '﷼',
    'Indonesia': 'Rp',
    'Thailand': '฿',
    'Malaysia': 'RM',
    'Vietnam': '₫',
    'Philippines': '₱',
    'Nigeria': '₦',
    'Mexico': '\$',
    'Brazil': 'R\$',
    'South Africa': 'R',
    'Singapore': 'S\$',
    'New Zealand': 'NZ\$',
    'Switzerland': 'CHF',
    'Sweden': 'kr',
    'Norway': 'kr',
    'Denmark': 'kr',
    'Turkey': '₺',
    'UAE': 'د.إ',
    'Kuwait': 'KD',
    'Qatar': '﷼',
    'Nepal': 'रू',
  };

  List<String> get _countries => _countryCurrencyMap.keys.toList();

  void _onCountrySelected(BuildContext context, String country) {
    final currencyCode = _countryCurrencyMap[country] ?? '₹';
    Provider.of<CurrencyProvider>(
      context,
      listen: false,
    ).setCurrency(country, currencyCode);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CurrencyProvider>(
      builder: (context, currencyProvider, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            leading: const BackButton(color: Colors.black),
            title: const Text(
              'Currency Setup',
              style: TextStyle(color: Colors.black),
            ),
            backgroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            iconTheme: const IconThemeData(color: Colors.black),
          ),
          body: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Country',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => _showCountryPicker(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade100,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          currencyProvider.selectedCountry ??
                              'Choose Your Country',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black87,
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Currency Code',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.grey.shade100,
                  ),
                  child: Text(
                    currencyProvider.currencyCode.isEmpty
                        ? 'Select a country'
                        : currencyProvider.currencyCode,
                    style: const TextStyle(fontSize: 16, color: Colors.black87),
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: currencyProvider.selectedCountry == null
                        ? null
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Country set to ${currencyProvider.selectedCountry} (${currencyProvider.currencyCode})',
                                ),
                              ),
                            );
                            Navigator.pop(context);
                          },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: currencyProvider.selectedCountry == null
                          ? Colors.grey
                          : Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Save Country',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCountryPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) {
        return ListView.builder(
          itemCount: _countries.length,
          itemBuilder: (context, index) {
            final country = _countries[index];
            return ListTile(
              title: Text(country),
              onTap: () {
                Navigator.pop(context);
                _onCountrySelected(context, country);
              },
            );
          },
        );
      },
    );
  }
}
