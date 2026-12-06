
// Open a screen from anywhere:
//    Navigator.pushNamed(context, AppRoutes.settings);
//    Navigator.pushNamed(context, AppRoutes.productDetails, arguments: barcode);

import 'package:flutter/material.dart';

import '../bottom_nav.dart';
import '../features/history/history_screen.dart';
import '../features/product_details/product_details_screen.dart';
import '../features/settings/settings_screen.dart';
import '../screens/scanner_page.dart';

class AppRoutes {
  static const home = '/';
  static const productDetails = '/product-details';
  static const scanner = '/scanner';
  static const history = '/history';
  static const settings = '/settings';

  static final Map<String, WidgetBuilder> routes = {
    home: (_) => const BottomNav(),
    productDetails: (context) {
      final args = ModalRoute.of(context)!.settings.arguments;

      if (args is Map<String, dynamic>) {
        return ProductDetailsScreen(localProduct: args);
      } else if (args is String) {
        return ProductDetailsScreen(barcode: args);
      } else {
        return const ProductDetailsScreen();
      }
    },
    scanner: (_) => const ScannerPage(),
    history: (_) => const HistoryScreen(),
    settings: (_) => const SettingsScreen(),
  };
}
