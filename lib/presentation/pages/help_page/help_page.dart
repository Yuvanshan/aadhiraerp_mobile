import 'package:flutter/material.dart';

class HelpPage extends StatefulWidget {
  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<String> _helpTopics = [
    'Get started',
    'How to add items',
    'How to send receipts',
    'Close Account',
  ];

  List<String> get _filteredTopics {
    if (_searchQuery.isEmpty) return _helpTopics;
    return _helpTopics
        .where(
            (topic) => topic.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: BackButton(color: Colors.black),
        title: Text('Help Center', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            const SizedBox(height: 10),
            // Search bar
            TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Find your answer here',
                border: UnderlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // Filtered list or empty result
            Expanded(
              child: _filteredTopics.isEmpty
                  ? _buildNoResultView()
                  : ListView.builder(
                      itemCount: _filteredTopics.length,
                      itemBuilder: (context, index) {
                        final topic = _filteredTopics[index];
                        return ListTile(
                          title: Text(topic,
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w500)),
                          trailing:
                              Icon(Icons.arrow_forward_ios_rounded, size: 16),
                          onTap: () {
                            // TODO: Navigate to detailed help screen
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Tapped on "$topic"')),
                            );
                          },
                        );
                      },
                    ),
            ),

            // Additional Support Section
            const Divider(height: 40),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Get more questions?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'You may also send a message to our customer support for further questions or information.',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  // TODO: Implement contact form or email/message
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Redirecting to contact form...')),
                  );
                },
                child: Text('Get in touch with us'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  // TODO: Implement chat support
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Opening chat support...')),
                  );
                },
                icon: Icon(Icons.chat_bubble_outline),
                label: Text('Chat with our Customer Service'),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_off, size: 60, color: Colors.grey.shade300),
          const SizedBox(height: 20),
          Text(
            'No result for "${_searchQuery}"',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Try to enter another keyword that related',
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
