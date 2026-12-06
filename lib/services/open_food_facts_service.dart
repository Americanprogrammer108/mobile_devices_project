import 'dart:convert';
import 'package:http/http.dart' as http;
import 'pantry_category_mapper.dart';

class OpenFoodFactsService {
  OpenFoodFactsService({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;

  static const baseUrl = 'https://world.openfoodfacts.org';

  static const fields =
      'code,product_name,product_name_en,brands,'
      'categories_tags,image_front_url,'
      'image_front_small_url,quantity';

  static bool isBarcode(String value) {
    return RegExp(r'^\d{8,14}$').hasMatch(value);
  }

  // Creates a generic product without requiring the API.
  static Map<String, dynamic> generic(String query) {
    return {
      'name': isBarcode(query) ? 'Unknown product' : query,
      'barcode': isBarcode(query) ? query : '',
      'brand': '',
      'size': '',
      'packageSize': '',
      'imageUrl': '',
      'category': PantryCategoryMapper.suggest(productName: query),
      'generic': true,
    };
  }

  // Sends an HTTP request to Open Food Facts.
  Future<Map<String, dynamic>?> _get(
    Uri uri, {
    bool missingAllowed = false,
  }) async {
    final response = await _client
        .get(
          uri,
          headers: {
            'User-Agent': 'SmartPantry/1.0',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (missingAllowed && response.statusCode == 404) {
      return null;
    }

    if (response.statusCode != 200) {
      throw Exception('Open Food Facts HTTP ${response.statusCode}');
    }

    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  // Converts API data into the application's product format.
  Map<String, dynamic>? _map(Map raw, [String barcode = '']) {
    String value(String key) {
      return raw[key]?.toString().trim() ?? '';
    }

    final name = value('product_name_en').isNotEmpty
        ? value('product_name_en')
        : value('product_name');

    if (name.isEmpty) {
      return null;
    }

    final tags = raw['categories_tags'];

    return {
      'name': name,
      'barcode': value('code').isEmpty ? barcode : value('code'),
      'brand': value('brands'),
      'size': value('quantity'),
      'packageSize': value('quantity'),
      'category': PantryCategoryMapper.suggest(
        productName: name,
        tags: tags is List ? tags.map((e) => e.toString()) : const <String>[],
      ),
      'imageUrl': value('image_front_small_url').isNotEmpty
          ? value('image_front_small_url')
          : value('image_front_url'),
      'generic': false,
    };
  }

  // Retrieves a product using its barcode.
  Future<Map<String, dynamic>?> getProduct(String barcode) async {
    barcode = barcode.trim();

    if (!isBarcode(barcode)) {
      return null;
    }

    for (final code in [barcode, if (barcode.length == 12) '0$barcode']) {
      final body = await _get(
        Uri.parse(
          '$baseUrl/api/v2/product/$code.json',
        ).replace(queryParameters: {'fields': fields}),
        missingAllowed: true,
      );

      if (body != null && body['status'] == 1 && body['product'] is Map) {
        final product = _map(body['product'] as Map, barcode);

        if (product != null) {
          return product;
        }
      }
    }

    return null;
  }

  // Searches for products by name or barcode.
  Future<List<Map<String, dynamic>>> searchProducts(String query) async {
    query = query.trim();

    if (query.isEmpty) {
      return [];
    }

    if (isBarcode(query)) {
      final product = await getProduct(query);

      return product == null ? [] : [product];
    }

    final body = await _get(
      Uri.parse('$baseUrl/cgi/search.pl').replace(
        queryParameters: {
          'search_terms': query,
          'search_simple': '1',
          'action': 'process',
          'json': '1',
          'page_size': '20',
          'fields': fields,
        },
      ),
    );

    final raw = body?['products'];

    if (raw is! List) {
      throw const FormatException('Missing product list');
    }

    final seen = <String>{};
    final results = <Map<String, dynamic>>[];

    for (final entry in raw) {
      if (entry is! Map) {
        continue;
      }

      final product = _map(entry);

      if (product == null) {
        continue;
      }

      final code = product['barcode'].toString();

      final key = code.isEmpty
          ? "${product['name']}|${product['brand']}"
          : code;

      if (seen.add(key)) {
        results.add(product);
      }
    }

    return results;
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
