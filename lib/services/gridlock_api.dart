import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// The browser and local Python API run on the same computer during development.
class GridlockApi {
  static const _baseUrl = String.fromEnvironment(
    'GRIDLOCK_API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  static bool get usesBackend => kIsWeb;

  static Future<List<Map<String, dynamic>>> load(String collection) async {
    final response = await http
        .get(Uri.parse('$_baseUrl/api/$collection'))
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Gridlock API returned ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as List<dynamic>;
    return data.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  static Future<void> save(
    String collection,
    Map<String, Object?> payload,
  ) async {
    final response = await http
        .post(
          Uri.parse('$_baseUrl/api/$collection'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Gridlock API returned ${response.statusCode}');
    }
  }

  static Future<bool> isAvailable() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/api/health'))
          .timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
