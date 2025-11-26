import 'package:telephony/telephony.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'interactive_sms_service.dart';
import 'token_service.dart';

class SmsListenerService {
  static final SmsListenerService _instance = SmsListenerService._internal();
  factory SmsListenerService() => _instance;
  SmsListenerService._internal();

  final Telephony _telephony = Telephony.instance;
  final InteractiveSmsService _menuService = InteractiveSmsService();
  final TokenService _tokenService = TokenService();

  bool _isListening = false;

  /// Initialize the SMS listener
  Future<void> initialize() async {
    if (_isListening) return;

    bool? permissionsGranted = await _telephony.requestPhoneAndSmsPermissions;
    if (permissionsGranted != true) {
      print('SMS permissions not granted');
      return;
    }

    _telephony.listenIncomingSms(
      onNewMessage: _handleIncomingSms,
      onBackgroundMessage: backgroundMessageHandler,
    );

    _isListening = true;
    print('SMS Listener initialized');
  }

  /// Handle incoming SMS (Foreground)
  Future<void> _handleIncomingSms(SmsMessage message) async {
    await _processMessage(message.address, message.body);
  }

  /// Process the message logic
  static Future<void> _processMessage(String? sender, String? body) async {
    if (sender == null || body == null) return;

    print('Received SMS from $sender: $body');

    try {
      final service = InteractiveSmsService();
      // This method now handles finding the menu, creating the interaction, and triggering the STK push
      final response = await service.handleIncomingSms(sender, body);
      
      if (response != null) {
        print('Processed Interactive SMS. Response: $response');
      }
    } catch (e) {
      print('Error processing SMS: $e');
    }
  }
}

/// Top-level function for background handling
@pragma('vm:entry-point')
void backgroundMessageHandler(SmsMessage message) async {
  // Initialize necessary services if needed (e.g. Hive)
  // Note: Background execution has limitations. 
  // For complex logic, consider using WorkManager to schedule a job.
  await SmsListenerService._processMessage(message.address, message.body);
}
