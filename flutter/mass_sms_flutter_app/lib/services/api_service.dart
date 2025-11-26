import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
    // Get balances (airtime, token, bundles)
    Future<Map<String, dynamic>> getBalances() async {
      final response = await http.get(
        Uri.parse('$baseUrl/bundles/balances'),
        headers: {
          'Content-Type': 'application/json',
          if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
        },
      );
      return jsonDecode(response.body);
    }

    // Get transaction stats
    Future<Map<String, dynamic>> getTransactionStats() async {
      final response = await http.get(
        Uri.parse('$baseUrl/bundles/transaction-stats'),
        headers: {
          'Content-Type': 'application/json',
          if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
        },
      );
      return jsonDecode(response.body);
    }

    // Get recent transactions
    Future<List<dynamic>> getRecentTransactions() async {
      final response = await http.get(
        Uri.parse('$baseUrl/bundles/recent-transactions'),
        headers: {
          'Content-Type': 'application/json',
          if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
        },
      );
      return jsonDecode(response.body);
    }
  final String baseUrl;
  String? jwtToken;

  ApiService(this.baseUrl);

  // Login
  Future<bool> login(String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      body: jsonEncode({'username': username, 'password': password}),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      jwtToken = data['token'];
      return true;
    }
    return false;
  }

  // STK Push Payment
  Future<Map<String, dynamic>> stkPush({
    required String phone,
    required int amount,
    required String accountRef,
    required String transactionDesc,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mpesa/stkpush'),
      headers: {
        'Content-Type': 'application/json',
        if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
      },
      body: jsonEncode({
        'phone': phone,
        'amount': amount,
        'accountRef': accountRef,
        'transactionDesc': transactionDesc,
      }),
    );
    return jsonDecode(response.body);
  }

  // Send Mass SMS
  Future<Map<String, dynamic>> sendSms({
    required String message,
    required List<String> recipients,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/sms/send'),
      headers: {
        'Content-Type': 'application/json',
        if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
      },
      body: jsonEncode({
        'message': message,
        'recipients': recipients,
      }),
    );
    return jsonDecode(response.body);
  }

  // Get SMS Campaigns
  Future<List<dynamic>> getCampaigns() async {
    final response = await http.get(
      Uri.parse('$baseUrl/mass-sms/campaigns-analytics'),
      headers: {
        'Content-Type': 'application/json',
        if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
      },
    );
    return jsonDecode(response.body);
  }

  // Get Account Balance
  Future<Map<String, dynamic>> getAccountBalance() async {
    final response = await http.get(
      Uri.parse('$baseUrl/mpesa/accountbalance'),
      headers: {
        'Content-Type': 'application/json',
        if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
      },
    );
    return jsonDecode(response.body);
  }

  // Add more endpoints as needed...

  // Register FCM token
  Future<bool> registerFcmToken(String token) async {
    final response = await http.post(
      Uri.parse('$baseUrl/notifications/register-token'),
      headers: {
        'Content-Type': 'application/json',
        if (jwtToken != null) 'Authorization': 'Bearer $jwtToken',
      },
      body: jsonEncode({'token': token}),
    );
    return response.statusCode == 200;
  }
}
