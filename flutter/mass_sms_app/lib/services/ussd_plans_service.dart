import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ussd_plan.dart';

class UssdPlansService {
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

  // Get all plans
  Future<List<UssdPlan>> getPlans({String? category}) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;
    
    String url = '$baseUrl/ussd-plans';
    if (category != null) {
      url += '?categories[]=$category';
    }

    final response = await http.get(Uri.parse(url), headers: headers);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => UssdPlan.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load USSD plans');
    }
  }

  // Create plan
  Future<UssdPlan> createPlan(UssdPlan plan) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.post(
      Uri.parse('$baseUrl/ussd-plans'),
      headers: headers,
      body: jsonEncode(plan.toJson()),
    );

    if (response.statusCode == 201) {
      return UssdPlan.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to create USSD plan');
    }
  }

  // Update plan
  Future<UssdPlan> updatePlan(UssdPlan plan) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.put(
      Uri.parse('$baseUrl/ussd-plans/${plan.id}'),
      headers: headers,
      body: jsonEncode(plan.toJson()),
    );

    if (response.statusCode == 200) {
      return UssdPlan.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to update USSD plan');
    }
  }

  // Delete plan
  Future<void> deletePlan(int id) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.delete(
      Uri.parse('$baseUrl/ussd-plans/$id'),
      headers: headers,
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to delete USSD plan');
    }
  }

  // Duplicate plan
  Future<UssdPlan> duplicatePlan(int id) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.post(
      Uri.parse('$baseUrl/ussd-plans/$id/duplicate'),
      headers: headers,
    );

    if (response.statusCode == 201) {
      return UssdPlan.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to duplicate USSD plan');
    }
  }

  // Import plans
  Future<List<UssdPlan>> importPlans(String format, String data) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.post(
      Uri.parse('$baseUrl/ussd-plans/import'),
      headers: headers,
      body: jsonEncode({
        'format': format,
        'data': data,
      }),
    );

    if (response.statusCode == 201) {
      final result = jsonDecode(response.body);
      final List<dynamic> plans = result['plans'];
      return plans.map((json) => UssdPlan.fromJson(json)).toList();
    } else {
      throw Exception('Failed to import USSD plans');
    }
  }

  // Export plans
  Future<dynamic> exportPlans(String format, [List<int>? planIds]) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final body = {
      'format': format,
      if (planIds != null) 'planIds': planIds,
    };

    final response = await http.post(
      Uri.parse('$baseUrl/ussd-plans/export'),
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to export USSD plans');
    }
  }
}
