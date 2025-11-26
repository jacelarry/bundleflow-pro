import 'package:shared_preferences/shared_preferences.dart';

enum PhoneSmsProvider {
  urlLauncher, // Opens SMS app with pre-filled message
}

enum ApiSmsProvider {
  africastalking,
  custom, // user's own API
}

class SmsProviderConfig {
  static final SmsProviderConfig _instance = SmsProviderConfig._internal();
  factory SmsProviderConfig() => _instance;
  SmsProviderConfig._internal();

  static const String _apiProviderKey = 'api_sms_provider';
  static const String _atApiKeyKey = 'africastalking_api_key';
  static const String _atUsernameKey = 'africastalking_username';

  Future<PhoneSmsProvider> getPhoneProvider() async {
    // Only URL Launcher is supported
    return PhoneSmsProvider.urlLauncher;
  }

  Future<void> setPhoneProvider(PhoneSmsProvider provider) async {
    // No-op, only one provider available
  }

  Future<ApiSmsProvider> getApiProvider() async {
    final prefs = await SharedPreferences.getInstance();
    final providerName = prefs.getString(_apiProviderKey) ?? 'africastalking';
    
    return providerName == 'custom' 
        ? ApiSmsProvider.custom 
        : ApiSmsProvider.africastalking;
  }

  Future<void> setApiProvider(ApiSmsProvider provider) async {
    final prefs = await SharedPreferences.getInstance();
    final providerName = provider == ApiSmsProvider.custom 
        ? 'custom' 
        : 'africastalking';
    await prefs.setString(_apiProviderKey, providerName);
  }

  // Africa's Talking credentials
  Future<void> saveAfricasTalkingCredentials(String apiKey, String username) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_atApiKeyKey, apiKey);
    await prefs.setString(_atUsernameKey, username);
  }

  Future<Map<String, String?>> getAfricasTalkingCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'apiKey': prefs.getString(_atApiKeyKey),
      'username': prefs.getString(_atUsernameKey),
    };
  }

  Future<bool> isAfricasTalkingConfigured() async {
    final creds = await getAfricasTalkingCredentials();
    return creds['apiKey'] != null && 
           creds['username'] != null &&
           creds['apiKey']!.isNotEmpty && 
           creds['username']!.isNotEmpty;
  }

  Future<void> clearAfricasTalkingCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_atApiKeyKey);
    await prefs.remove(_atUsernameKey);
  }

  // Get provider display names
  String getPhoneProviderName(PhoneSmsProvider provider) {
    return 'SMS App (via URL Launcher)';
  }

  String getApiProviderName(ApiSmsProvider provider) {
    switch (provider) {
      case ApiSmsProvider.africastalking:
        return 'Africa\'s Talking';
      case ApiSmsProvider.custom:
        return 'Custom API';
    }
  }
}
