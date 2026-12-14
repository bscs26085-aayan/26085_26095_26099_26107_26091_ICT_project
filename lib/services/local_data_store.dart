import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

import '../models/jam_report.dart';
import '../models/traffic_observation.dart';
import '../models/survey_response.dart';
import 'gridlock_api.dart';

class LocalDataStore {
  static bool get usesSharedBackend => kIsWeb;

  static const _jamReportsKey = 'jam_reports';
  static const _trafficObservationsKey = 'traffic_observations';
  static const _surveyResponsesKey = 'survey_responses';
  static const _pendingPrefix = 'gridlock_pending_';
  static final _preferences = SharedPreferencesAsync();

  // Store all reports as one JSON list, so the same helper can load them later.
  static Future<bool> saveJamReport(JamReport report) async {
    final savedReports = await loadJamReports();
    savedReports.add(report.toJson());
    await _preferences.setString(_jamReportsKey, jsonEncode(savedReports));
    return _saveToBackend('jam-reports', report.toJson());
  }

  static Future<List<Map<String, dynamic>>> loadJamReports() async {
    return _loadSynced('jam-reports', _jamReportsKey);
  }

  // Save observations separately from jam reports so each page can load its own data.
  static Future<bool> saveTrafficObservation(
      TrafficObservation observation) async {
    final saved = await _loadList(_trafficObservationsKey);
    saved.add(observation.toJson());
    await _preferences.setString(_trafficObservationsKey, jsonEncode(saved));
    return _saveToBackend('observations', observation.toJson());
  }

  static Future<List<Map<String, dynamic>>> loadTrafficObservations() async {
    return _loadSynced('observations', _trafficObservationsKey);
  }

  static Future<bool> saveSurveyResponse(SurveyResponse response) async {
    final saved = await _loadList(_surveyResponsesKey);
    saved.add(response.toJson());
    await _preferences.setString(_surveyResponsesKey, jsonEncode(saved));
    return _saveToBackend('surveys', response.toJson());
  }

  static Future<List<Map<String, dynamic>>> loadSurveyResponses() async {
    return _loadSynced('surveys', _surveyResponsesKey);
  }

  // Read shared web data when online, retry pending uploads, and keep a local cache.
  static Future<List<Map<String, dynamic>>> _loadSynced(
      String collection, String cacheKey) async {
    if (!kIsWeb) return _loadList(cacheKey);
    try {
      final remote = await GridlockApi.load(collection);
      final pending = await _loadList('$_pendingPrefix$collection');
      final failed = <Map<String, dynamic>>[];
      for (final item in pending) {
        try {
          await GridlockApi.save(
            collection,
            Map<String, Object?>.from(item),
          );
        } catch (_) {
          failed.add(item);
        }
      }
      await _preferences.setString(
        '$_pendingPrefix$collection',
        jsonEncode(failed),
      );
      final combined = _mergeById(remote, failed);
      await _preferences.setString(cacheKey, jsonEncode(combined));
      return combined;
    } catch (_) {
      final cached = await _loadList(cacheKey);
      final pending = await _loadList('$_pendingPrefix$collection');
      return _mergeById(cached, pending);
    }
  }

  static Future<bool> _saveToBackend(
      String collection, Map<String, Object?> payload) async {
    if (!kIsWeb) return true;
    try {
      await GridlockApi.save(collection, payload);
      return true;
    } catch (_) {
      // Keep offline submissions queued until a later successful connection.
      final queueKey = '$_pendingPrefix$collection';
      final pending = await _loadList(queueKey);
      pending.add(Map<String, dynamic>.from(payload));
      await _preferences.setString(queueKey, jsonEncode(pending));
      return false;
    }
  }

  static List<Map<String, dynamic>> _mergeById(
    List<Map<String, dynamic>> first,
    List<Map<String, dynamic>> second,
  ) {
    final merged = <String, Map<String, dynamic>>{};
    for (final item in [...first, ...second]) {
      merged['${item['id']}'] = item;
    }
    return merged.values.toList();
  }

  static Future<List<Map<String, dynamic>>> _loadList(String key) async {
    final savedText = await _preferences.getString(key);
    if (savedText == null || savedText.isEmpty) return [];
    final decoded = jsonDecode(savedText) as List<dynamic>;
    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
