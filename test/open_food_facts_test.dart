import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile_devices_project/services/open_food_facts_service.dart';

void main() {
  test('Generic item preserves the product name', () {
    final product = OpenFoodFactsService.generic('milk');

    expect(product['name'], 'milk');
    expect(product['generic'], true);
    expect(product['barcode'], '');
    expect(product['brand'], '');
  });

  test('Generic barcode item preserves the barcode', () {
    final product = OpenFoodFactsService.generic('3017620422003');

    expect(product['name'], 'Unknown product');
    expect(product['barcode'], '3017620422003');
    expect(product['generic'], true);
  });

  test('Product search returns real API data', () async {
    final client = MockClient((request) async {
      expect(request.url.queryParameters['search_terms'], 'milk');

      return http.Response(
        jsonEncode({
          'products': [
            {
              'code': '12345678',
              'product_name': 'Milk',
              'brands': 'Example Brand',
              'quantity': '1 L',
            },
          ],
        }),
        200,
      );
    });

    final service = OpenFoodFactsService(client: client);

    final products = await service.searchProducts('milk');

    expect(products.length, 1);
    expect(products.first['name'], 'Milk');
    expect(products.first['brand'], 'Example Brand');
    expect(products.first['generic'], false);

    client.close();
  });

  test('Search with no results returns an empty list', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'products': []}), 200);
    });

    final service = OpenFoodFactsService(client: client);

    final products = await service.searchProducts('milk');

    expect(products, isEmpty);

    client.close();
  });

  test('HTTP 503 is detected correctly', () async {
    final client = MockClient((request) async {
      return http.Response('Service Unavailable', 503);
    });

    final service = OpenFoodFactsService(client: client);

    await expectLater(service.searchProducts('milk'), throwsException);

    client.close();
  });

  test('Barcode lookup retrieves product details', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/v2/product/3017620422003.json');

      return http.Response(
        jsonEncode({
          'status': 1,
          'product': {
            'code': '3017620422003',
            'product_name': 'Nutella',
            'brands': 'Ferrero',
            'categories_tags': ['en:spreads'],
            'quantity': '400 g',
          },
        }),
        200,
      );
    });

    final service = OpenFoodFactsService(client: client);

    final product = await service.getProduct('3017620422003');

    expect(product, isNotNull);
    expect(product!['name'], 'Nutella');
    expect(product['brand'], 'Ferrero');
    expect(product['packageSize'], '400 g');

    client.close();
  });

  test('Unknown barcode returns null', () async {
    final client = MockClient((request) async {
      return http.Response(jsonEncode({'status': 0}), 200);
    });

    final service = OpenFoodFactsService(client: client);

    final product = await service.getProduct('3017620422003');

    expect(product, isNull);

    client.close();
  });

  test('Invalid barcode does not send an HTTP request', () async {
    bool requested = false;

    final client = MockClient((request) async {
      requested = true;

      return http.Response('{}', 200);
    });

    final service = OpenFoodFactsService(client: client);

    final product = await service.getProduct('invalid');

    expect(product, isNull);
    expect(requested, false);

    client.close();
  });
}
