import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const UrlShortenerApp());
}

class UrlShortenerApp extends StatelessWidget {
  const UrlShortenerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'URL Shortener',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _statsController = TextEditingController();

  String shortenedUrl = '';
  bool isLoading = false;
  bool isStatsLoading = false;
  Map<String, dynamic>? statsData;

  Future<void> shortenUrl() async {
    final url = _urlController.text.trim();

    if (url.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a URL')));
      return;
    }

    setState(() {
      isLoading = true;
      shortenedUrl = '';
    });

    try {
      final response = await http.post(
        Uri.parse('https://url-shortener-backend-lk1y.onrender.com/shorten'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'original_url': url}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          shortenedUrl = data['short_url'];
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server error: ${response.statusCode}')),
        );
      }
    } catch (e) {
      String message = 'Something went wrong';

      if (e.toString().contains('Failed host lookup')) {
        message = 'No internet connection';
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    setState(() {
      isLoading = false;
    });
  }

  Future<void> checkStats() async {
    final shortCode = _statsController.text.trim();

    if (shortCode.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter short code')));
      return;
    }

    setState(() {
      isStatsLoading = true;
      statsData = null;
    });

    try {
      final response = await http.get(
        Uri.parse(
          'https://url-shortener-backend-lk1y.onrender.com/stats/$shortCode',
        ),
      );

      if (response.statusCode == 200) {
        setState(() {
          statsData = jsonDecode(response.body);
        });
      } else if (response.statusCode == 404) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Short code not found')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Server error: ${response.statusCode}')),
        );
      }
    } catch (e) {
      String message = 'Something went wrong';

      if (e.toString().contains('Failed host lookup')) {
        message = 'No internet connection';
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }

    setState(() {
      isStatsLoading = false;
    });
  }

  Future<void> openShortUrl() async {
    if (shortenedUrl.isEmpty) return;

    final uri = Uri.parse(shortenedUrl);

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open URL')));
    }
  }

  void copyUrl() {
    Clipboard.setData(ClipboardData(text: shortenedUrl));

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  @override
  void dispose() {
    _urlController.dispose();
    _statsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('URL Shortener'), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          child: SizedBox(
            width: 500,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    controller: _urlController,
                    decoration: const InputDecoration(
                      labelText: 'Enter URL',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : shortenUrl,
                      child: isLoading
                          ? const CircularProgressIndicator()
                          : const Text('Shorten URL'),
                    ),
                  ),

                  const SizedBox(height: 30),

                  if (shortenedUrl.isNotEmpty) ...[
                    SelectableText(
                      shortenedUrl,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElevatedButton(
                          onPressed: copyUrl,
                          child: const Text('Copy'),
                        ),
                        const SizedBox(width: 20),
                        ElevatedButton(
                          onPressed: openShortUrl,
                          child: const Text('Open'),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 40),
                  const Divider(),
                  const SizedBox(height: 20),

                  TextField(
                    controller: _statsController,
                    decoration: const InputDecoration(
                      labelText: 'Enter short code for stats',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isStatsLoading ? null : checkStats,
                      child: isStatsLoading
                          ? const CircularProgressIndicator()
                          : const Text('Check Stats'),
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (statsData != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Original URL: ${statsData!['original_url']}'),
                            const SizedBox(height: 10),
                            Text('Clicks: ${statsData!['clicks']}'),
                            const SizedBox(height: 10),
                            Text('Short Code: ${statsData!['short_code']}'),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
