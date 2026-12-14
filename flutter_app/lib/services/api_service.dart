import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  String _baseUrl;
  String? _token;

  ApiService({String? baseUrl}) : _baseUrl = baseUrl ?? defaultBaseUrl();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String hostedBaseUrl = 'https://office-meal-delivery.onrender.com';

  static String defaultBaseUrl() {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (kIsWeb) {
      final base = Uri.base;
      // When served directly by Render or local backend, talk to the same origin.
      if ((base.host == 'localhost' || base.host == '127.0.0.1') &&
          base.port != 3000) {
        return hostedBaseUrl;
      }
      if (base.scheme == 'http' || base.scheme == 'https') {
        return base.origin;
      }
      return hostedBaseUrl;
    }
    return hostedBaseUrl;
  }

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String url) {
    var cleaned = url.trim();
    while (cleaned.endsWith('/')) {
      cleaned = cleaned.substring(0, cleaned.length - 1);
    }
    if (cleaned.isNotEmpty) {
      _baseUrl = cleaned;
    }
  }

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> _headers() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await http
              .get(uri, headers: _headers())
              .timeout(const Duration(seconds: 45));
          break;
        case 'POST':
          response = await http
              .post(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 45));
          break;
        case 'PUT':
          response = await http
              .put(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 45));
          break;
        case 'PATCH':
          response = await http
              .patch(uri, headers: _headers(), body: jsonEncode(body ?? {}))
              .timeout(const Duration(seconds: 45));
          break;
        case 'DELETE':
          response = await http
              .delete(uri, headers: _headers())
              .timeout(const Duration(seconds: 45));
          break;
        default:
          throw ApiException('Unsupported HTTP method $method');
      }
    } catch (e) {
      throw ApiException(
        'Cannot connect to server at $_baseUrl. Please check the server URL and make sure the backend is running.',
      );
    }

    Map<String, dynamic> parsed = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          parsed = decoded;
        }
      } catch (_) {
        // ignore non-json
      }
    }

    if (response.statusCode >= 400) {
      final errMsg =
          parsed['error']?.toString() ?? 'Request failed (${response.statusCode})';
      throw ApiException(errMsg, statusCode: response.statusCode);
    }

    return parsed;
  }

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) =>
      _request('POST', path, body: body);

  Future<Map<String, dynamic>> put(String path, [Map<String, dynamic>? body]) =>
      _request('PUT', path, body: body);

  Future<Map<String, dynamic>> patch(String path, [Map<String, dynamic>? body]) =>
      _request('PATCH', path, body: body);

  Future<Map<String, dynamic>> delete(String path) => _request('DELETE', path);
}
