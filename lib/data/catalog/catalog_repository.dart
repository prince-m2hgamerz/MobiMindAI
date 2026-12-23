import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../domain/models/model_info.dart';

/// Loads and validates the bundled verified model catalog.
class CatalogRepository {
  CatalogRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String assetPath = 'assets/catalog/models_catalog.json';

  final AssetBundle _bundle;
  ModelCatalog? _cache;

  Future<ModelCatalog> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = await _bundle.loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Model catalog root must be an object');
    }
    final catalog = ModelCatalog.fromJson(decoded);
    if (catalog.models.isEmpty) {
      throw const FormatException('Model catalog contains no valid models');
    }
    _cache = catalog;
    return catalog;
  }

  ModelInfo? findById(ModelCatalog catalog, String id) {
    for (final model in catalog.models) {
      if (model.id == id) return model;
    }
    return null;
  }
}
