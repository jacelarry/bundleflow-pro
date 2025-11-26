import 'dart:convert';
import 'api_client.dart';
import '../models/user.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final ApiClient _apiClient = ApiClient();

  User? _currentUser;

  Future<void> initialize() async {
    await _apiClient.loadToken();
    if (_apiClient.isAuthenticated) {
      try {
        final token = _apiClient.token;
        if (token != null) {
          final claims = _decodeJwt(token);
          _currentUser = User(
            id: claims['id'] is int ? claims['id'] : int.tryParse('${claims['id']}') ?? 0,
            email: claims['email'] as String?,
            phone: claims['phone'] as String?,
            role: claims['role'] as String? ?? 'user',
          );
        }
      } catch (_) {
        // Ignore invalid token
      }
    }
  }

  bool get isAuthenticated => _apiClient.isAuthenticated;
  String? get userEmail => _currentUser?.email;
  String? get userPhone => _currentUser?.phone;
  int? get userId => _currentUser?.id;
  bool get isAdmin => _currentUser?.isAdmin ?? false;
  User? get currentUser => _currentUser;

  // Admin registration
  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.postJson(
      '/api/auth/register',
      body: {
        'email': email,
        'password': password,
      },
    );

    _currentUser = User(
      id: response['id'],
      email: response['email'],
      role: response['role'] ?? 'admin',
    );

    return response;
  }

  // Admin login
  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiClient.postJson(
      '/api/auth/login',
      body: {
        'email': email,
        'password': password,
      },
    );

    final token = response['token'];
    await _apiClient.saveToken(token);

    try {
      final claims = _decodeJwt(token);
      _currentUser = User(
        id: claims['id'] is int ? claims['id'] : int.tryParse('${claims['id']}') ?? 0,
        email: claims['email'] as String? ?? email,
        phone: claims['phone'] as String?,
        role: claims['role'] as String? ?? 'user',
      );
    } catch (_) {
      _currentUser = User(id: 0, email: email, role: 'user');
    }

    return {
      'token': token,
      'user': {
        'id': _currentUser!.id,
        'email': _currentUser!.email,
        'phone': _currentUser!.phone,
        'role': _currentUser!.role,
      }
    };
  }

  // User requests OTP (phone only)
  Future<Map<String, dynamic>> requestOtp(String phone) async {
    final response = await _apiClient.postJson(
      '/api/auth/otp/request',
      body: {'phone': phone},
    );
    return response;
  }

  // User resends OTP (enforces cooldown on backend)
  Future<Map<String, dynamic>> resendOtp(String phone) async {
    final response = await _apiClient.postJson(
      '/api/auth/otp/resend',
      body: {'phone': phone},
    );
    return response;
  }

  // User verifies OTP to obtain token
  Future<Map<String, dynamic>> verifyOtp(String phone, String code) async {
    final response = await _apiClient.postJson(
      '/api/auth/otp/verify',
      body: {'phone': phone, 'code': code},
    );
    final token = response['token'];
    await _apiClient.saveToken(token);
    try {
      final claims = _decodeJwt(token);
      _currentUser = User(
        id: claims['id'] is int ? claims['id'] : int.tryParse('${claims['id']}') ?? 0,
        phone: claims['phone'] as String? ?? phone,
        email: claims['email'] as String?,
        role: claims['role'] as String? ?? 'user',
      );
    } catch (_) {
      _currentUser = User(id: 0, phone: phone, role: 'user');
    }
    return {'token': token};
  }

  Future<void> logout() async {
    await _apiClient.clearToken();
    _currentUser = null;
  }

  Map<String, dynamic> _decodeJwt(String token) {
    final parts = token.split('.');
    if (parts.length != 3) {
      throw const FormatException('Invalid JWT');
    }
    final normalized = base64Url.normalize(parts[1]);
    final payload = utf8.decode(base64Url.decode(normalized));
    return jsonDecode(payload) as Map<String, dynamic>;
  }

  Future<bool> checkAuth() async {
    if (!_apiClient.isAuthenticated) return false;
    try {
      await _apiClient.getJson('/api/tokens/balance', requiresAuth: true);
      return true;
    } catch (e) {
      await logout();
      return false;
    }
  }
}
