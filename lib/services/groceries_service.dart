import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/switch/grocery_model.dart';

/// Thrown when Open Food Facts responds 429 (too many requests in a minute).
class OpenFoodFactsRateLimitException implements Exception {
  const OpenFoodFactsRateLimitException();

  @override
  String toString() =>
      'Troppe richieste a Open Food Facts. Riprova tra qualche istante.';
}

class OpenFoodFactsServiceException implements Exception {
  final String reason;

  const OpenFoodFactsServiceException(this.reason);

  @override
  String toString() => 'Richiesta ad Open Food Facts fallita: $reason';
}

class GroceriesService {
  // Replace this with your real app name, version and contact before release.
  static const Map<String, String> _headers = {
    'User-Agent':
    'YourAppName - Android/iOS - Version 1.0.0 (contact@yourdomain.com)',
    'Accept': 'application/json',
  };

  static const String _productBaseUrl =
      'https://world.openfoodfacts.org/api/v3';

  static const String _searchBaseUrl =
      'https://search.openfoodfacts.org/search';

  /// Fields exposed by the current search-a-licious index.
  static const String _searchFields =
      'code,product_name,brands,image_url,categories,countries,'
      'environmental_score_grade,environmental_score_score,'
      'nutrition_grades,quantity';

  /// Server-side filter for products sold in Italy.
  static const String _italyFilter = 'countries:"en:italy"';

  static final RegExp _barcodePattern = RegExp(r'^\d{8,14}$');

  static final RegExp _languagePrefixPattern =
  RegExp(r'^[a-zA-Z]{2}:');

  static bool looksLikeBarcode(String query) {
    return _barcodePattern.hasMatch(query.trim());
  }

  /// GET with retries for transient failures.
  static Future<http.Response> _getWithRetry(
      Uri url, {
        int maxAttempts = 3,
      }) async {
    Object? lastError;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await http
            .get(url, headers: _headers)
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 429) {
          throw const OpenFoodFactsRateLimitException();
        }

        if (response.statusCode == 200) {
          return response;
        }

        lastError = 'HTTP ${response.statusCode}';
      } on OpenFoodFactsRateLimitException {
        rethrow;
      } on TimeoutException catch (error) {
        lastError = error;
      } catch (error) {
        lastError = error;
      }

      if (attempt < maxAttempts) {
        await Future.delayed(
          Duration(milliseconds: 300 * attempt),
        );
      }
    }

    throw OpenFoodFactsServiceException(lastError.toString());
  }

  /// Converts product API and search API responses into the keys
  /// expected by GroceryProduct.fromJson.
  static GroceryProduct _parseProduct(Map<String, dynamic> raw) {
    final json = Map<String, dynamic>.from(raw);

    // API v3.1 renamed ecoscore_* to environmental_score_*.
    // Supply both names so either model mapping continues to work.
    final grade = _normalizeGrade(
      json['environmental_score_grade'] ??
          json['ecoscore_grade'],
    );

    json['environmental_score_grade'] = grade;
    json['ecoscore_grade'] = grade;

    final score = json['environmental_score_score'] ??
        json['ecoscore_score'];

    if (score != null) {
      json['environmental_score_score'] ??= score;
      json['ecoscore_score'] ??= score;
    }

    // Search returns "categories" and "countries".
    // The product API returns "categories_tags" and "countries_tags".
    json['categories_tags'] ??= json['categories'];
    json['categories'] ??= json['categories_tags'];

    json['countries_tags'] ??= json['countries'];
    json['countries'] ??= json['countries_tags'];

    // Search returns brands as normalized tags, sometimes with "xx:".
    final brands = json['brands'];

    if (brands is List) {
      final cleanedBrands = _cleanBrandTags(brands);

      json['brands'] = cleanedBrands.join(', ');
      json['brands_tags'] = cleanedBrands;
    }

    // Clean brand tags returned by the product API as well.
    for (final key in ['brands_tags', 'brands_hierarchy']) {
      final value = json[key];

      if (value is List) {
        json[key] = _cleanBrandTags(value);
      }
    }

    // Fall back to the display-oriented brand hierarchy if necessary.
    final currentBrands = json['brands'];
    final brandHierarchy = json['brands_hierarchy'];

    if ((currentBrands == null ||
        currentBrands.toString().trim().isEmpty) &&
        brandHierarchy is List) {
      json['brands'] = _cleanBrandTags(brandHierarchy).join(', ');
    }

    return GroceryProduct.fromJson(json);
  }

  static List<GroceryProduct> _parseHits(List<dynamic> hits) {
    return hits
        .whereType<Map<String, dynamic>>()
        .map(_parseProduct)
        .toList();
  }

  static String? _normalizeGrade(dynamic value) {
    if (value == null) return null;

    var grade = value.toString().trim().toLowerCase();

    if (grade.isEmpty) return null;

    grade = grade.replaceFirst(_languagePrefixPattern, '');

    const validGrades = <String>{
      'a+',
      'a',
      'b',
      'c',
      'd',
      'e',
      'f',
    };

    // This also rejects unknown, not-applicable and empty values.
    return validGrades.contains(grade) ? grade : null;
  }

  static List<String> _cleanBrandTags(List<dynamic> values) {
    return values
        .map((value) => _cleanBrandTag(value.toString()))
        .where((value) => value.isNotEmpty)
        .toList();
  }

  static String _cleanBrandTag(String tag) {
    return tag
        .replaceFirst(_languagePrefixPattern, '')
        .replaceAll('-', ' ')
        .trim();
  }

  /// Product API uses countries_tags, search API uses countries.
  static bool _isSoldInItaly(Map<String, dynamic> json) {
    final value = json['countries_tags'] ?? json['countries'];

    if (value is List) {
      return value.any(_isItalyTag);
    }

    if (value is String) {
      return value.split(',').any(_isItalyTag);
    }

    // Strict mode: products with missing country data are excluded.
    return false;
  }

  static bool _isItalyTag(dynamic value) {
    final tag = value.toString().trim().toLowerCase();

    final normalizedTag =
    tag.replaceFirst(_languagePrefixPattern, '');

    return normalizedTag == 'italy' || normalizedTag == 'italia';
  }

  static List<Map<String, dynamic>> _italianHits(
      List<dynamic> hits,
      ) {
    return hits
        .whereType<Map<String, dynamic>>()
        .where(_isSoldInItaly)
        .toList();
  }

  static String _escapeQueryValue(String value) {
    return value
        .replaceAll('\\', '\\\\')
        .replaceAll('"', r'\"');
  }

  /// Fetch a product directly by its barcode number.
  ///
  /// The country is only known after fetching the product.
  /// Non-Italian products are rejected before being returned.
  /// Products without an eco-score are still returned.
  static Future<GroceryProduct?> searchByBarcode(
      String barcode,
      ) async {
    final cleanBarcode = barcode.trim();

    if (cleanBarcode.isEmpty) return null;

    // No fields filter: the product endpoint returns the full product.
    final url = Uri.parse(
      '$_productBaseUrl/product/$cleanBarcode',
    );

    final response = await _getWithRetry(url);

    final json =
    jsonDecode(response.body) as Map<String, dynamic>;

    final rawProduct = json['product'];

    if (rawProduct is! Map<String, dynamic>) {
      return null;
    }

    if (!_isSoldInItaly(rawProduct)) {
      return null;
    }

    return _parseProduct(rawProduct);
  }

  /// Search for products by name or keyword, ranked by text relevance.
  ///
  /// Only products sold in Italy with a valid eco-score are returned.
  static Future<List<GroceryProduct>> searchByKeyword(
      String query, {
        int pageSize = 20,
      }) async {
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty) return [];

    final escapedQuery = _escapeQueryValue(cleanQuery);

    final url = Uri.parse(_searchBaseUrl).replace(
      queryParameters: {
        'q': '($escapedQuery) AND $_italyFilter',
        'page_size': '$pageSize',
        'fields': _searchFields,
        'boost_phrase': 'true',
      },
    );

    final response = await _getWithRetry(url);

    final json =
    jsonDecode(response.body) as Map<String, dynamic>;

    final hits =
        (json['hits'] as List<dynamic>?) ?? <dynamic>[];

    // Apply the filters locally as well, in case country or score
    // information is missing or the server ignores a filter.
    final scoredItalianHits =
    _italianHits(hits).where((hit) {
      final grade = hit['environmental_score_grade'] ??
          hit['ecoscore_grade'];

      return _normalizeGrade(grade) != null;
    }).toList();

    return _parseHits(scoredItalianHits);
  }

  /// Fetch eco-friendlier Italian alternatives for a product.
  static Future<List<GroceryProduct>> getEcoFriendlyAlternatives(
      GroceryProduct product, {
        int maxResults = 20,
      }) async {
    final categoryTag = _bestCategoryTag(product);

    if (categoryTag == null) return [];

    final escapedCategoryTag = _escapeQueryValue(categoryTag);

    final query =
        'categories:"$escapedCategoryTag" AND '
        'environmental_score_score:[* TO *] AND '
        '$_italyFilter';

    final url = Uri.parse(_searchBaseUrl).replace(
      queryParameters: {
        'q': query,
        'page_size': '${maxResults + 5}',
        'fields': _searchFields,
        'sort_by': '-environmental_score_score',
      },
    );

    final response = await _getWithRetry(url);

    final json =
    jsonDecode(response.body) as Map<String, dynamic>;

    final hits =
        (json['hits'] as List<dynamic>?) ?? <dynamic>[];

    final rawProducts = _parseHits(_italianHits(hits));

    final alternatives = rawProducts
        .where(
          (candidate) =>
      candidate.barcode != product.barcode &&
          candidate.ecoscore != null &&
          candidate.ecoRank > product.ecoRank,
    )
        .toList()
      ..sort((a, b) => b.ecoRank.compareTo(a.ecoRank));

    return alternatives.take(maxResults).toList();
  }

  static String? _bestCategoryTag(GroceryProduct product) {
    final categories = product.categoriesTags;

    if (categories != null && categories.isNotEmpty) {
      return categories.last;
    }

    return null;
  }
}