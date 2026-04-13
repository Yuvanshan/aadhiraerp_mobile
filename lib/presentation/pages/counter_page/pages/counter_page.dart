import 'package:flutter/material.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/widgets/new_sale_button.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:aadhira_erp/presentation/pages/counter_page/pages/sale_page.dart';
import 'package:audioplayers/audioplayers.dart';

class CounterPage extends StatefulWidget {
  const CounterPage({super.key});

  @override
  CounterPageState createState() => CounterPageState();
}

class CounterPageState extends State<CounterPage>
    with SingleTickerProviderStateMixin {
  bool _showSearchBar = false;
  bool _showSalePage = false;
  final TextEditingController _searchController = TextEditingController();
  final List<String> _allProducts = [];
  List<String> _filteredProducts = [];

  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  late AudioPlayer _audioPlayer;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: const Offset(0.0, 0.0),
    ).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));
    _searchController.addListener(_filterProducts);
    _filteredProducts = _allProducts;
    _audioPlayer = AudioPlayer();
  }

  void _toggleSearchBar() {
    setState(() {
      _showSearchBar = !_showSearchBar;
      if (_showSearchBar) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  void _filterProducts() {
    String query = _searchController.text.toLowerCase();
    setState(() {
      _filteredProducts = _allProducts
          .where((product) => product.toLowerCase().contains(query))
          .toList();
    });
  }

  void _openBarcodeScanner() {
    final size = MediaQuery.of(context).size;

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Center(
            child: Container(
              width: size.width * 0.7,
              height: size.width * 0.9,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: MobileScanner(
                      onDetect: (BarcodeCapture capture) {
                        final barcode = capture.barcodes.first;
                        if (barcode.rawValue != null) {
                          _audioPlayer.play(AssetSource('sounds/beep.mp3'));
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text('Scanned: ${barcode.rawValue}')),
                          );
                        }
                      },
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A1A3C),
            Color(0xFF1A3C78),
            Color(0xFF2E5A9C),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -size.width * 0.3,
            left: -size.width * 0.2,
            child: Container(
              width: size.width * 0.8,
              height: size.width * 0.8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withAlpha((0.05 * 255).toInt()),
              ),
            ),
          ),
          _showSalePage
              ? SalePage(
                  onBack: () {
                    setState(() {
                      _showSalePage = false;
                    });
                  },
                )
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            DropdownButton<String>(
                              value: "Category",
                              onChanged: (String? value) {},
                              items: const [
                                DropdownMenuItem(
                                    value: "Category", child: Text("Category")),
                              ],
                              dropdownColor: const Color(0xFF1A3C78),
                              style: const TextStyle(color: Colors.white),
                            ),
                            Row(
                              children: [
                                IconButton(
                                    icon: const Icon(Icons.search,
                                        color: Colors.white),
                                    onPressed: _toggleSearchBar),
                                IconButton(
                                    icon: const Icon(Icons.qr_code_scanner,
                                        color: Colors.white),
                                    onPressed: _openBarcodeScanner),
                                IconButton(
                                    icon: const Icon(Icons.view_list,
                                        color: Colors.white),
                                    onPressed: () {}),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        NewSaleButton(
                          onTap: () {
                            setState(() {
                              _showSalePage = true;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _filteredProducts.length,
                          itemBuilder: (context, index) {
                            return ListTile(
                              title: Text(
                                _filteredProducts[index],
                                style: const TextStyle(color: Colors.white),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SlideTransition(
              position: _slideAnimation,
              child: _showSearchBar
                  ? Container(
                      color: const Color(0xFF1A3C78),
                      padding: const EdgeInsets.all(16),
                      child: SafeArea(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: "Search...",
                            hintStyle: const TextStyle(color: Colors.white54),
                            prefixIcon:
                                const Icon(Icons.search, color: Colors.white),
                            suffixIcon: IconButton(
                              icon:
                                  const Icon(Icons.clear, color: Colors.white),
                              onPressed: () {
                                _searchController.clear();
                                _toggleSearchBar();
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.white10,
                          ),
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}
