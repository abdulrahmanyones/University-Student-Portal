
import 'dart:convert';
import 'package:http/http.dart' as http;

class BookApi {
  static Future<List<dynamic>> searchBooks(String query) async {
    final url = Uri.https(
      'openlibrary.org',
      '/search.json',
      {
        'q': query,
        'fields': 'title,author_name,cover_i,first_publish_year',
        'limit': '10',
      },
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['docs'] as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load books: ${response.statusCode}',
      );
    }
  }
}
