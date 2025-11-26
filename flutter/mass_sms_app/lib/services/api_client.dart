import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  // Dynamic backend URL selection.
  // Candidates include common emulator/local patterns and stored user override.
  // Will auto-select first reachable /health endpoint.
  static String baseUrl = 'https://warm-oranges-refuse.loca.lt';
  static final List<String> candidateBaseUrls = [
    // LocalTunnel public URL for external access
    'https://warm-oranges-refuse.loca.lt',
  ];
  bool _baseUrlValidated = false;
  
  String? _token;

  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    // Load saved token
    _token = prefs.getString('auth_token');
    // Load saved base URL override if present
    final savedBase = prefs.getString('api_base_url');
    if (savedBase != null && savedBase.isNotEmpty) {
      baseUrl = savedBase;
    }
  }

  Future<void> _persistBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('api_base_url', url);
  }

  Future<void> autoSelectBaseUrl({Duration timeout = const Duration(seconds: 2)}) async {
    if (_baseUrlValidated) return; // Skip if already validated in this session
    for (final candidate in candidateBaseUrls) {
      try {
        final uri = Uri.parse('$candidate/health');
        final resp = await http.get(uri).timeout(timeout);
        if (resp.statusCode == 200) {
          baseUrl = candidate;
          _baseUrlValidated = true;
          await _persistBaseUrl(candidate);
          return;
        }
      } catch (_) {
        // Ignore and try next
      }
    }
    // Leave baseUrl as-is; will surface connection error on first request.
  }

  Future<void> saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  String? get token => _token;
  bool get isAuthenticated => _token != null;

  Map<String, String> _getHeaders({bool includeAuth = false}) {
    final headers = {
      'Content-Type': 'application/json',
    };
    
    if (includeAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    
    return headers;
  }

  Future<http.Response> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
  }) async {
    await autoSelectBaseUrl();
    final url = Uri.parse('$baseUrl$endpoint');
    final response = await http.post(
      url,
      headers: _getHeaders(includeAuth: requiresAuth),
      body: body != null ? jsonEncode(body) : null,
    );
    return response;
  }

  Future<http.Response> get(
    String endpoint, {
    bool requiresAuth = false,
  }) async {
    await autoSelectBaseUrl();
    final url = Uri.parse('$baseUrl$endpoint');
    final response = await http.get(
      url,
      headers: _getHeaders(includeAuth: requiresAuth),
    );
    return response;
  }

  Future<Map<String, dynamic>> postJson(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$endpoint');
      print('[API DEBUG] POST $endpoint');
      print('[API DEBUG] Full URL: $url');
      print('[API DEBUG] Headers: "+_getHeaders(includeAuth: requiresAuth).toString()');
      print('[API DEBUG] Body: ${body != null ? jsonEncode(body) : null}');
      final response = await post(endpoint, body: body, requiresAuth: requiresAuth);
      print('[API DEBUG] Response status: ${response.statusCode}');
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        print('[API DEBUG] Error response: ${response.body}');
        throw ApiException(
          message: error['message'] ?? 'Request failed',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      print('[API DEBUG] Exception: $e, baseUrl=$baseUrl, endpoint=$endpoint');
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'Connection failed (POST $endpoint). Checked baseUrl=$baseUrl. Ensure device & server share network or configure ngrok.',
        statusCode: 0,
      );
    }
  }

  Future<Map<String, dynamic>> getJson(
    String endpoint, {
    bool requiresAuth = false,
  }) async {
    try {
      final response = await get(endpoint, requiresAuth: requiresAuth);
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        throw ApiException(
          message: error['message'] ?? 'Request failed',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'Connection failed (GET $endpoint). Checked baseUrl=$baseUrl. Ensure device & server share network or configure ngrok.',
        statusCode: 0,
      );
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException({required this.message, required this.statusCode});

  @override
  String toString() => message;
}
