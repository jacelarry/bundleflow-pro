import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_client.dart';

class PaymentVerificationService {
  static final PaymentVerificationService _instance = PaymentVerificationService._internal();
  factory PaymentVerificationService() => _instance;
  PaymentVerificationService._internal();

  final ApiClient _apiClient = ApiClient();

  /// Verify payment by sending M-PESA SMS confirmation
  Future<Map<String, dynamic>> verifySmsPayment({
    required String phoneNumber,
    required String smsText,
  }) async {
    try {
      final response = await _apiClient.postJson(
        '/api/payment-verification/sms-verify',
        body: {
          'phoneNumber': phoneNumber,
          'smsText': smsText,
        },
        requiresAuth: false, // Public endpoint
      );

      return response;
    } catch (e) {
      throw Exception('Payment verification failed: $e');
    }
  }

  /// Check payment status
  Future<Map<String, dynamic>> checkPaymentStatus(String transactionId) async {
    try {
      final response = await _apiClient.getJson(
        '/api/payment-verification/status/$transactionId',
        requiresAuth: true,
      );

      return response;
    } catch (e) {
      throw Exception('Failed to check payment status: $e');
    }
  }

  /// Parse M-PESA SMS to extract transaction details
  Map<String, dynamic>? parseMpesaSms(String smsText) {
    // Example SMS: "RBK1234567 Confirmed. You have sent Ksh350.00 to 0728258408 JACE LARRY..."
    
    final transactionIdMatch = RegExp(r'([A-Z0-9]{10})\s+Confirmed', caseSensitive: false).firstMatch(smsText);
    final amountMatch = RegExp(r'Ksh([\d,]+\.?\d*)', caseSensitive: false).firstMatch(smsText);
    final recipientMatch = RegExp(r'to\s+(0\d{9})', caseSensitive: false).firstMatch(smsText);

    if (transactionIdMatch == null || amountMatch == null) {
      return null;
    }

    return {
      'transactionId': transactionIdMatch.group(1),
      'amount': double.parse(amountMatch.group(1)!.replaceAll(',', '')),
      'recipient': recipientMatch?.group(1),
      'isValid': recipientMatch?.group(1) == '0728258408', // Your number
    };
  }
}
