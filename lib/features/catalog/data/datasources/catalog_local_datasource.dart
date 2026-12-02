import 'dart:convert';

import 'package:flutter/services.dart';

import '../../../../core/constants/app_constants.dart';

class CatalogLocalDataSource {
  Future<Map<String, dynamic>> loadBundledCatalog() async {
    final raw = await rootBundle.loadString(AppConstants.catalogAssetPath);
    return jsonDecode(raw) as Map<String, dynamic>;
  }
}
