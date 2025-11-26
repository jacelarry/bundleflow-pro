import 'dart:convert';
import 'package:http/http.dart' as http;
import 'sms_provider_config.dart';
import 'token_service.dart';

class SmsApiService {
  static final SmsApiService _instance = SmsApiService._internal();
  factory SmsApiService() => _instance;
  SmsApiService._internal();

  final SmsProviderConfig _providerConfig = SmsProviderConfig();
  final TokenService _tokenService = TokenService();

  Future<bool> sendSmsViaApi(String phoneNumber, String message) async {
    final provider = await _providerConfig.getApiProvider();
    
    switch (provider) {
      case ApiSmsProvider.africastalking:
        return await _sendViaAfricasTalking(phoneNumber, message);
      case ApiSmsProvider.custom:
        return await _sendViaCustomApi(phoneNumber, message);
    }
  }

  Future<bool> _sendViaAfricasTalking(String phoneNumber, String message) async {
    try {
      final creds = await _providerConfig.getAfricasTalkingCredentials();
      
      if (creds['apiKey'] == null || creds['username'] == null) {
        throw Exception('Africa\'s Talking credentials not configured');
      }

      final response = await http.post(
        Uri.parse('https://api.africastalking.com/version1/messaging'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'apiKey': creds['apiKey']!,
          'Accept': 'application/json',
        },
        body: {
          'username': creds['username']!,
          'to': phoneNumber,
          'message': message,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final recipients = data['SMSMessageData']['Recipients'] as List;
        if (recipients.isNotEmpty && recipients[0]['status'] == 'Success') {
          return true;
        } else {
          throw Exception('Africa\'s Talking error: ${recipients[0]['status']}');
        }
      } else {
        throw Exception('API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Error sending SMS via Africa\'s Talking: $e');
    }
  }

  Future<bool> _sendViaCustomApi(String phoneNumber, String message) async {
    try {
      final apiUrl = await _tokenService.getApiUrl();
      final apiKey = await _tokenService.getApiKey();
      
      if (apiUrl == null || apiKey == null || apiUrl.isEmpty || apiKey.isEmpty) {
        throw Exception('Custom API credentials not configured');
      }

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'to': phoneNumber,
          'message': message,
        }),
      );

      if (response.statusCode == 200) {
        return true;
      } else {
        throw Exception('API Error: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      throw Exception('Error sending SMS via custom API: $e');
    }
  }

  Future<Map<String, dynamic>> sendBulkSmsViaApi(
    List<String> phoneNumbers,
    String message,
  ) async {
    int sent = 0;
    int failed = 0;
    final List<String> failedNumbers = [];

    print('[DEBUG] Sending to numbers:');
    for (String number in phoneNumbers) {
      print(number);
    }

    for (String number in phoneNumbers) {
      try {
        final success = await sendSmsViaApi(number, message);
        if (success) {
          sent++;
        } else {
          failed++;
          failedNumbers.add(number);
        }
        // Small delay to avoid rate limiting
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        failed++;
        failedNumbers.add(number);
      }
    }

    return {
      'sent': sent,
      'failed': failed,
      'failedNumbers': failedNumbers,
      'total': phoneNumbers.length,
    };
  }

  Future<Map<String, dynamic>> checkApiBalance() async {
    final provider = await _providerConfig.getApiProvider();
    
    switch (provider) {
      case ApiSmsProvider.africastalking:
        return await _checkAfricasTalkingBalance();
      case ApiSmsProvider.custom:
        return await _checkCustomApiBalance();
    }
  }

  Future<Map<String, dynamic>> _checkAfricasTalkingBalance() async {
    try {
      final creds = await _providerConfig.getAfricasTalkingCredentials();
      
      if (creds['apiKey'] == null || creds['username'] == null) {
        throw Exception('Africa\'s Talking credentials not configured');
      }

      final response = await http.get(
        Uri.parse('https://api.africastalking.com/version1/user?username=${creds['username']}'),
        headers: {
          'apiKey': creds['apiKey']!,
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'balance': data['UserData']['balance'] ?? 'Unknown',
          'currency': 'USD', // Africa's Talking uses USD
          'provider': 'Africa\'s Talking',
        };
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } catch (e) {
      return {
        'balance': 'Error',
        'currency': 'USD',
        'error': e.toString(),
        'provider': 'Africa\'s Talking',
      };
    }
  }

  Future<Map<String, dynamic>> _checkCustomApiBalance() async {
    try {
      final apiUrl = await _tokenService.getApiUrl();
      final apiKey = await _tokenService.getApiKey();
      
      if (apiUrl == null || apiKey == null || apiUrl.isEmpty || apiKey.isEmpty) {
        throw Exception('Custom API credentials not configured');
      }

      final response = await http.get(
        Uri.parse('$apiUrl/balance'),
        headers: {
          'Authorization': 'Bearer $apiKey',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'balance': data['balance'] ?? 0,
          'currency': data['currency'] ?? 'USD',
          'provider': 'Custom API',
        };
      } else {
        throw Exception('API Error: ${response.statusCode}');
      }
    } catch (e) {
      return {
        'balance': 'Error',
        'currency': 'USD',
        'error': e.toString(),
        'provider': 'Custom API',
      };
    }
  }

  Future<bool> isConfigured() async {
    final provider = await _providerConfig.getApiProvider();
    
    switch (provider) {
      case ApiSmsProvider.africastalking:
        return await _providerConfig.isAfricasTalkingConfigured();
      case ApiSmsProvider.custom:
        final apiUrl = await _tokenService.getApiUrl();
        final apiKey = await _tokenService.getApiKey();
        return apiUrl != null && 
               apiKey != null && 
               apiUrl.isNotEmpty && 
               apiKey.isNotEmpty;
    }
  }
}
