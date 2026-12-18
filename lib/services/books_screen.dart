
import 'package:flutter/material.dart';
import 'book_api.dart';

class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  List<dynamic> _books = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasSearched = false;

  Future<void> _searchBooks() async {
    final query = _searchController.text.trim();

    if (query.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a book name.';
        _books = [];
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
    });

    try {
      final results = await BookApi.searchBooks(query);

      if (!mounted) return;

      setState(() {
        _books = results;
        _isLoading = false;

        if (results.isEmpty) {
          _errorMessage = 'No books found.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _books = [];
        _errorMessage = 'Failed to load books. Check your internet.';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Books Library'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchBooks(),

              decoration: InputDecoration(
                hintText: 'Search for a book or subject',
                prefixIcon: const Icon(Icons.search),

                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _searchBooks,
                ),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (_isLoading)
              const CircularProgressIndicator(),

            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 15,
                  ),
                ),
              ),

            if (!_isLoading &&
                !_hasSearched &&
                _errorMessage == null)
              const Text('Search for your favorite books'),

            Expanded(
              child: ListView.builder(
                itemCount: _books.length,

                itemBuilder: (context, index) {
                  final book = _books[index];

                  final title =
                      book['title'] ?? 'Unknown Title';

                  final authors =
                      (book['author_name'] as List?)
                          ?.join(', ') ??
                          'Unknown Author';

                  final year =
                      book['first_publish_year'] ?? 'Unknown';

                  final coverId = book['cover_i'];

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),

                    child: ListTile(
                      contentPadding: const EdgeInsets.all(10),

                      leading: coverId != null
                          ? Image.network(
                        'https://covers.openlibrary.org/b/id/$coverId-M.jpg',
                        width: 55,
                        height: 75,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const Icon(
                          Icons.book,
                          size: 40,
                        ),
                      )
                          : const Icon(
                        Icons.book,
                        size: 40,
                      ),

                      title: Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      subtitle: Text(
                        '$authors\nYear: $year',
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
