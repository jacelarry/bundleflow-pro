import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/automation_control.dart';

class AutomationControlService {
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

  // Get status
  Future<AutomationControl> getStatus(int sellerId) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.get(
      Uri.parse('$baseUrl/automation-control/$sellerId/status'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return AutomationControl.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to get automation status');
    }
  }

  // Start automation
  Future<void> start(int sellerId) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.post(
      Uri.parse('$baseUrl/automation-control/$sellerId/start'),
      headers: headers,
      body: jsonEncode({'startedBy': 'APP_USER'}),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to start automation');
    }
  }

  // Stop automation
  Future<void> stop(int sellerId, StopMode mode) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.post(
      Uri.parse('$baseUrl/automation-control/$sellerId/stop'),
      headers: headers,
      body: jsonEncode({
        'mode': mode.toString().split('.').last,
        'stoppedBy': 'APP_USER',
      }),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to stop automation');
    }
  }

  // Pause automation
  Future<void> pause(int sellerId, [int? duration]) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final body = {
      'pausedBy': 'APP_USER',
      if (duration != null) 'duration': duration,
    };

    final response = await http.post(
      Uri.parse('$baseUrl/automation-control/$sellerId/pause'),
      headers: headers,
      body: jsonEncode(body),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to pause automation');
    }
  }

  // Resume automation
  Future<void> resume(int sellerId) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.post(
      Uri.parse('$baseUrl/automation-control/$sellerId/resume'),
      headers: headers,
      body: jsonEncode({'resumedBy': 'APP_USER'}),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to resume automation');
    }
  }

  // Get logs
  Future<List<AutomationLog>> getLogs(int sellerId) async {
    final baseUrl = await _baseUrl;
    final headers = await _headers;

    final response = await http.get(
      Uri.parse('$baseUrl/automation-control/$sellerId/logs'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => AutomationLog.fromJson(json)).toList();
    } else {
      throw Exception('Failed to get automation logs');
    }
  }
}
