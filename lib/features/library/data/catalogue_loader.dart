import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../domain/catalogue.dart';
import '../domain/catalogue_exception.dart';

const catalogueAssetPath = 'assets/catalogue/systems.json';

/// Loads the bundled catalogue. Throws [CatalogueFormatException] if the
/// asset is not valid JSON or fails validation.
Future<Catalogue> loadCatalogue({
  AssetBundle? bundle,
  String path = catalogueAssetPath,
}) async {
  final raw = await (bundle ?? rootBundle).loadString(path);
  return parseCatalogue(raw);
}

Catalogue parseCatalogue(String raw) {
  final Object? json;
  try {
    json = jsonDecode(raw);
  } on FormatException catch (e) {
    throw CatalogueFormatException('catalogue', 'invalid JSON: ${e.message}');
  }
  return Catalogue.fromJson(json);
}
