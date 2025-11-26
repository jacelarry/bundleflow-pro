import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';


class TokenService {
  static final TokenService _instance = TokenService._internal();
  factory TokenService() => _instance;
  TokenService._internal();

  final ApiClient _apiClient = ApiClient();
  static const String _phoneTokenKey = 'sms_tokens_phone';
  static const String _apiTokenKey = 'sms_tokens_api';
  static const String _apiKeyKey = 'api_key';
  static const String _apiUrlKey = 'api_url';

  // Fetch both token balances from backend
  Future<Map<String, int>> fetchAllTokenBalances() async {
    try {
      final phoneRes = await _apiClient.getJson('/api/tokens/balance?type=phone', requiresAuth: true);
      final apiRes = await _apiClient.getJson('/api/tokens/balance?type=api', requiresAuth: true);
      final phoneBal = phoneRes['balance'] as int? ?? 0;
      final apiBal = apiRes['balance'] as int? ?? 0;
      await setTokens(phoneBal, type: 'phone');
      await setTokens(apiBal, type: 'api');
      return {'phone': phoneBal, 'api': apiBal};
    } catch (e) {
      // If backend fails, return cached values
      return {
        'phone': await getTokens(type: 'phone'),
        'api': await getTokens(type: 'api'),
      };
    }
  }

  Future<int> fetchTokensFromBackend({String type = 'phone'}) async {
    try {
      final response = await _apiClient.getJson('/api/tokens/balance?type=$type', requiresAuth: true);
      final balance = response['balance'] as int;
      await setTokens(balance, type: type);
      return balance;
    } catch (e) {
      return await getTokens(type: type);
    }
  }

  Future<int> getTokens({String type = 'phone'}) async {
    final prefs = await SharedPreferences.getInstance();
    final key = type == 'api' ? _apiTokenKey : _phoneTokenKey;
    return prefs.getInt(key) ?? 0;
  }

  Future<void> setTokens(int tokens, {String type = 'phone'}) async {
    final prefs = await SharedPreferences.getInstance();
    final key = type == 'api' ? _apiTokenKey : _phoneTokenKey;
    await prefs.setInt(key, tokens);
  }

  Future<void> addTokens(int tokens, {String type = 'phone'}) async {
    final currentTokens = await getTokens(type: type);
    await setTokens(currentTokens + tokens, type: type);
  }

  Future<bool> useTokens(int count, {String type = 'phone'}) async {
    final currentTokens = await getTokens(type: type);
    if (currentTokens >= count) {
      await setTokens(currentTokens - count, type: type);
      // Sync with backend
      try {
        await _apiClient.postJson(
          '/api/tokens/consume',
          body: {'count': count, 'tokenType': type},
          requiresAuth: true,
        );
      } catch (e) {
        // Ignore backend sync errors, local cache is primary
      }
      return true;
    }
    return false;
  }

  // Purchase tokens via M-Pesa Till Number
  Future<Map<String, dynamic>> purchaseTokens({
    required String phoneNumber,
    required int amount,
    String type = 'phone',
  }) async {
    try {
      final response = await _apiClient.postJson(
        '/api/payments/mpesa/stk',
        body: {
          'phone': phoneNumber,
          'amount': amount,
          'tokenType': type,
        },
        requiresAuth: true,
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> hasEnoughTokens(int required, {String type = 'phone'}) async {
    final currentTokens = await getTokens(type: type);
    return currentTokens >= required;
  }

  Future<void> saveApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, apiKey);
  }

  Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey);
  }

  Future<void> saveApiUrl(String apiUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, apiUrl);
  }

  Future<String?> getApiUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiUrlKey);
  }

  Future<void> clearApiCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_apiKeyKey);
    await prefs.remove(_apiUrlKey);
  }

  Future<Map<String, dynamic>> getTokenInfo() async {
    final phoneTokens = await getTokens(type: 'phone');
    final apiTokens = await getTokens(type: 'api');
    final apiKey = await getApiKey();
    final apiUrl = await getApiUrl();

    return {
      'phoneTokens': phoneTokens,
      'apiTokens': apiTokens,
      'hasApiKey': apiKey != null && apiKey.isNotEmpty,
      'hasApiUrl': apiUrl != null && apiUrl.isNotEmpty,
    };
  }
}
