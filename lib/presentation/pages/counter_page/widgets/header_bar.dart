import 'package:flutter/material.dart';

class HeaderBar extends StatelessWidget {
  final VoidCallback onMenuPressed;

  const HeaderBar({super.key, required this.onMenuPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60, // Ensures it fits within available space
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.menu, color: Colors.black, size: 32),
                  onPressed: onMenuPressed,
                ),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline,
                      color: Colors.black, size: 32),
                  onPressed: () {},
                ),
                IconButton(
                  icon: const Icon(Icons.help_outline,
                      color: Colors.black, size: 32),
                  onPressed: () {},
                ),
              ],
            ),
            IconButton(
              icon: const Icon(Icons.cloud_upload_outlined,
                  color: Colors.black, size: 32),
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }
}
