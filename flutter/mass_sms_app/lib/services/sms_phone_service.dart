import 'package:url_launcher/url_launcher.dart';
import 'phone_info_service.dart';
import 'sms_provider_config.dart';

class SmsPhoneService {
  static final SmsPhoneService _instance = SmsPhoneService._internal();
  factory SmsPhoneService() => _instance;
  SmsPhoneService._internal();

  final PhoneInfoService _phoneInfoService = PhoneInfoService();

  // Track current active provider
  PhoneSmsProvider? _lastUsedProvider;

  PhoneSmsProvider? get lastUsedProvider => _lastUsedProvider;

  Future<bool> sendSms(String phoneNumber, String message) async {
    // Always use URL Launcher for SMS (most compatible method)
    return await _sendViaUrlLauncher(phoneNumber, message);
  }

  Future<bool> _sendViaUrlLauncher(String phoneNumber, String message) async {
    try {
      final Uri smsUri = Uri(
        scheme: 'sms',
        path: phoneNumber,
        queryParameters: {'body': message},
      );

      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
        _lastUsedProvider = PhoneSmsProvider.urlLauncher;
        return true;
      } else {
        throw Exception('Could not launch SMS app');
      }
    } catch (e) {
      throw Exception('URL Launcher send failed: $e');
    }
  }

  Future<Map<String, dynamic>> sendBulkSms(
    List<String> phoneNumbers,
    String message, {
    Function(int sent, int total, int currentBatch)? onProgress,
  }) async {
    final brand = await _phoneInfoService.getPhoneBrand();
    final batchSize = _phoneInfoService.getSmsBatchSize(brand);
    final batchDelay = _phoneInfoService.getBatchDelay(brand);
    
    int counter = 0;
    int sent = 0;
    int failed = 0;
    int currentBatch = 1;
    final List<String> failedNumbers = [];

    for (String number in phoneNumbers) {
      counter++;
      
      try {
        await sendSms(number, message);
        sent++;
        
        // Report progress
        if (onProgress != null) {
          onProgress(sent, phoneNumbers.length, currentBatch);
        }
        
        // Add a small delay between individual messages (3 seconds)
        if (counter < phoneNumbers.length) {
          await Future.delayed(const Duration(seconds: 3));
        }
        
        // If we've reached the batch limit, add longer delay before next batch
        if (counter % batchSize == 0 && counter < phoneNumbers.length) {
          currentBatch++;
          await Future.delayed(Duration(seconds: batchDelay));
        }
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
      'batches': currentBatch,
    };
  }

  String formatPhoneNumber(String phoneNumber) {
    // Remove all non-numeric characters except +
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    
    // Ensure the number starts with + or add country code if needed
    if (!cleaned.startsWith('+')) {
      // Add your default country code here if needed
      cleaned = '+1$cleaned'; // Default to US, modify as needed
    }
    
    return cleaned;
  }

  bool isValidPhoneNumber(String phoneNumber) {
    // Basic validation: check if it has at least 10 digits
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    return cleaned.length >= 10;
  }
}
