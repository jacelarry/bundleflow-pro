import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class MpesaService {
  static final MpesaService _instance = MpesaService._internal();
  factory MpesaService() => _instance;
  MpesaService._internal();

  // M-Pesa Daraja API credentials (Sandbox/Production)
  static const String _consumerKeyKey = 'mpesa_consumer_key';
  static const String _consumerSecretKey = 'mpesa_consumer_secret';
  static const String _passKeyKey = 'mpesa_pass_key';
  static const String _shortCodeKey = 'mpesa_short_code';
  static const String _callbackUrlKey = 'mpesa_callback_url';
  static const String _environmentKey = 'mpesa_environment'; // 'sandbox' or 'production'

  Future<void> saveCredentials({
    required String consumerKey,
    required String consumerSecret,
    required String passKey,
    required String shortCode,
    required String callbackUrl,
    required String environment,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_consumerKeyKey, consumerKey);
    await prefs.setString(_consumerSecretKey, consumerSecret);
    await prefs.setString(_passKeyKey, passKey);
    await prefs.setString(_shortCodeKey, shortCode);
    await prefs.setString(_callbackUrlKey, callbackUrl);
    await prefs.setString(_environmentKey, environment);
  }

  Future<Map<String, String?>> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'consumerKey': prefs.getString(_consumerKeyKey),
      'consumerSecret': prefs.getString(_consumerSecretKey),
      'passKey': prefs.getString(_passKeyKey),
      'shortCode': prefs.getString(_shortCodeKey),
      'callbackUrl': prefs.getString(_callbackUrlKey),
      'environment': prefs.getString(_environmentKey) ?? 'sandbox',
    };
  }

  Future<bool> isConfigured() async {
    final creds = await getCredentials();
    return creds['consumerKey'] != null &&
        creds['consumerSecret'] != null &&
        creds['passKey'] != null &&
        creds['shortCode'] != null;
  }

  String _getBaseUrl(String environment) {
    return environment == 'production'
        ? 'https://api.safaricom.co.ke'
        : 'https://sandbox.safaricom.co.ke';
  }

  Future<String?> _getAccessToken() async {
    try {
      final creds = await getCredentials();
      final consumerKey = creds['consumerKey'];
      final consumerSecret = creds['consumerSecret'];
      final environment = creds['environment'] ?? 'sandbox';

      if (consumerKey == null || consumerSecret == null) {
        throw Exception('M-Pesa credentials not configured');
      }

      final credentials = base64Encode(utf8.encode('$consumerKey:$consumerSecret'));
      final url = '${_getBaseUrl(environment)}/oauth/v1/generate?grant_type=client_credentials';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Authorization': 'Basic $credentials',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['access_token'];
      } else {
        throw Exception('Failed to get access token: ${response.body}');
      }
    } catch (e) {
      throw Exception('Error getting access token: $e');
    }
  }

  Future<Map<String, dynamic>> initiateStkPush({
    required String phoneNumber,
    required double amount,
    required String accountReference,
    required String transactionDesc,
  }) async {
    try {
      final creds = await getCredentials();
      final shortCode = creds['shortCode'];
      final passKey = creds['passKey'];
      final callbackUrl = creds['callbackUrl'];
      final environment = creds['environment'] ?? 'sandbox';

      if (shortCode == null || passKey == null || callbackUrl == null) {
        throw Exception('M-Pesa credentials not configured');
      }

      // Get access token
      final accessToken = await _getAccessToken();
      if (accessToken == null) {
        throw Exception('Failed to get access token');
      }

      // Format phone number (remove + and ensure it starts with 254)
      String formattedPhone = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
      if (formattedPhone.startsWith('0')) {
        formattedPhone = '254${formattedPhone.substring(1)}';
      } else if (!formattedPhone.startsWith('254')) {
        formattedPhone = '254$formattedPhone';
      }

      // Generate timestamp
      final timestamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[^0-9]'), '').substring(0, 14);

      // Generate password
      final password = base64Encode(utf8.encode('$shortCode$passKey$timestamp'));

      // Prepare request
      final url = '${_getBaseUrl(environment)}/mpesa/stkpush/v1/processrequest';
      
      final requestBody = {
        'BusinessShortCode': shortCode,
        'Password': password,
        'Timestamp': timestamp,
        'TransactionType': 'CustomerPayBillOnline',
        'Amount': amount.toInt().toString(),
        'PartyA': formattedPhone,
        'PartyB': shortCode,
        'PhoneNumber': formattedPhone,
        'CallBackURL': callbackUrl,
        'AccountReference': accountReference,
        'TransactionDesc': transactionDesc,
      };

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['ResponseCode'] == '0') {
        return {
          'success': true,
          'checkoutRequestId': responseData['CheckoutRequestID'],
          'merchantRequestId': responseData['MerchantRequestID'],
          'responseDescription': responseData['ResponseDescription'],
          'customerMessage': responseData['CustomerMessage'],
        };
      } else {
        return {
          'success': false,
          'error': responseData['errorMessage'] ?? responseData['ResponseDescription'] ?? 'STK Push failed',
          'responseCode': responseData['ResponseCode'],
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> queryTransactionStatus({
    required String checkoutRequestId,
  }) async {
    try {
      final creds = await getCredentials();
      final shortCode = creds['shortCode'];
      final passKey = creds['passKey'];
      final environment = creds['environment'] ?? 'sandbox';

      if (shortCode == null || passKey == null) {
        throw Exception('M-Pesa credentials not configured');
      }

      final accessToken = await _getAccessToken();
      if (accessToken == null) {
        throw Exception('Failed to get access token');
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(RegExp(r'[^0-9]'), '').substring(0, 14);
      final password = base64Encode(utf8.encode('$shortCode$passKey$timestamp'));

      final url = '${_getBaseUrl(environment)}/mpesa/stkpushquery/v1/query';
      
      final requestBody = {
        'BusinessShortCode': shortCode,
        'Password': password,
        'Timestamp': timestamp,
        'CheckoutRequestID': checkoutRequestId,
      };

      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      return jsonDecode(response.body);
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Trigger STK Push via the Node.js Backend
  Future<Map<String, dynamic>> triggerBackendStkPush({
    required String phoneNumber,
    required double amount,
    required String accountReference,
    required String transactionDesc,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final baseUrl = prefs.getString('api_url') ?? 'http://192.168.100.16:3000';
      
      final url = Uri.parse('$baseUrl/mpesa/trigger-stk');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneNumber': phoneNumber,
          'amount': amount,
          'reference': accountReference,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'checkoutRequestId': data['CheckoutRequestID'] ?? 'PENDING',
          'merchantRequestId': data['MerchantRequestID'] ?? 'PENDING',
          'responseDescription': 'STK Push Triggered via Backend',
        };
      } else {
        return {
          'success': false,
          'error': 'Backend Error: ${response.body}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Get queued payments for the agent to process
  Future<List<Map<String, dynamic>>> getQueuedPayments({String? tillNumber}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final baseUrl = prefs.getString('api_url') ?? 'http://192.168.100.16:3000';
      
      String url = '$baseUrl/mpesa/payments/queued';
      if (tillNumber != null) {
        url += '?till=$tillNumber';
      }
      
      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['ok'] == true && data['payments'] != null) {
          return List<Map<String, dynamic>>.from(data['payments']);
        }
      }
      return [];
    } catch (e) {
      print('Error fetching queued payments: $e');
      return [];
    }
  }

  /// Confirm delivery of a bundle
  Future<bool> confirmDelivery({
    required int paymentId,
    required bool success,
    Map<String, dynamic>? details,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final baseUrl = prefs.getString('api_url') ?? 'http://192.168.100.16:3000';
      
      final response = await http.post(
        Uri.parse('$baseUrl/mpesa/payments/confirm-delivery'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'id': paymentId,
          'success': success,
          'details': details ?? {},
        }),
      );

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error confirming delivery: $e');
      return false;
    }
  }
}
