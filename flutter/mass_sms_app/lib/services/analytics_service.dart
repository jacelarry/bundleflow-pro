import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AnalyticsService {
  Future<String> get _baseUrl async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_url') ?? 'http://localhost:3000';
  }

  Future<String?> get _token async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  Future<Map<String, String>> get _headers async {
    final token = await _token;
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> getDashboardStats() async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/dashboard'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load dashboard stats');
    }
  }

  Future<List<Map<String, dynamic>>> getRevenueChartData(String range) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/revenue-chart?range=$range'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to load chart data');
    }
  }

  Future<List<Map<String, dynamic>>> getAgentPerformance() async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.get(
      Uri.parse('$baseUrl/analytics/agent-performance'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to load agent performance');
    }
  }
}
