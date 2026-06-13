import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiService {
  // Replace with your real endpoint
  static const String _endpoint = 'https://example.com/api/scan';
  // Endpoint to fetch parser rules per country (replace with real)
  static const String _parsersBase = 'https://example.com/api/parsers';

  static Future<Map<String, dynamic>> sendScanResult(
    Map<String, dynamic> data,
  ) async {
    try {
      final resp = await http
          .post(
            Uri.parse(_endpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 15));
      return {'statusCode': resp.statusCode, 'body': resp.body};
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  static Future<Map<String, dynamic>?> fetchParsingRules(
    String countryCode,
  ) async {
    try {
      final url = '$_parsersBase/$countryCode';
      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final map = jsonDecode(resp.body) as Map<String, dynamic>;
        return map;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, String>>?> fetchAvailableCountries() async {
    try {
      final resp = await http
          .get(Uri.parse(_parsersBase))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        if (data is List) {
          return data.map<Map<String, String>>((e) {
            final code = e['code']?.toString() ?? '';
            final name = e['name']?.toString() ?? code;
            return {'code': code, 'name': name};
          }).toList();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Sync user preference for country to backend (replace endpoint)
  static const String _prefsEndpoint =
      'https://example.com/api/user/preferences';

  static Future<Map<String, dynamic>> syncCountryPreference(
    String countryCode,
  ) async {
    try {
      final resp = await http
          .post(
            Uri.parse(_prefsEndpoint),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'preferred_country': countryCode}),
          )
          .timeout(const Duration(seconds: 8));
      try {
        final body = jsonDecode(resp.body);
        return {'statusCode': resp.statusCode, 'body': body};
      } catch (_) {
        return {'statusCode': resp.statusCode, 'body': resp.body};
      }
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}
