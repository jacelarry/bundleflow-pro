import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/notification_helper.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _obscurePassword = true;
  // Track OTP request state for user login
  bool _otpRequested = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _loginAdmin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) {
        NotificationHelper.showSuccessSnackBar(context, 'Admin login successful');
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
      }
    } catch (e) {
      if (mounted) NotificationHelper.showErrorSnackBar(context, 'Login failed: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _requestOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      NotificationHelper.showErrorSnackBar(context, 'Enter phone number');
      return;
    }
    setState(() => _isLoading = true);
    try {
      print('[DEBUG] Requesting OTP for $phone');
      await _authService.requestOtp(phone);
      setState(() => _otpRequested = true);
      if (mounted) NotificationHelper.showSuccessSnackBar(context, 'OTP sent');
    } catch (e) {
      print('[DEBUG] OTP request error: $e');
      if (mounted) NotificationHelper.showErrorSnackBar(context, 'Failed to request OTP: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.isEmpty) {
      NotificationHelper.showErrorSnackBar(context, 'Enter phone number');
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _authService.resendOtp(phone);
      if (mounted) NotificationHelper.showSuccessSnackBar(context, 'OTP resent');
    } catch (e) {
      if (mounted) NotificationHelper.showErrorSnackBar(context, 'Resend failed: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtp() async {
    final phone = _phoneController.text.trim();
    final code = _otpController.text.trim();
    if (phone.isEmpty || code.isEmpty) {
      NotificationHelper.showErrorSnackBar(context, 'Enter phone & OTP');
      return;
    }
    setState(() => _isLoading = true);
    try {
      await _authService.verifyOtp(phone, code);
      if (mounted) {
        NotificationHelper.showSuccessSnackBar(context, 'Logged in');
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (route) => false);
      }
    } catch (e) {
      if (mounted) NotificationHelper.showErrorSnackBar(context, 'OTP verification failed: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.sms,
                    size: 80,
                    color: Theme.of(context).primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Mass SMS App',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Admin Login',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  // Admin login form
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your password';
                      }
                      if (value.length < 6) {
                        return 'Password must be at least 6 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _loginAdmin,
                    child: _isLoading ? const CircularProgressIndicator() : const Text('Login as Admin'),
                  ),
                  const Divider(height: 32),
                  Text(
                    'User Login (Phone OTP)',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Colors.grey[600],
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  // User login form (OTP)
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // User login form (OTP)
                  if (!_otpRequested) ...[
                    ElevatedButton(
                      onPressed: _isLoading ? null : _requestOtp,
                      child: _isLoading ? const CircularProgressIndicator() : const Text('Request OTP'),
                    ),
                  ] else ...[
                    TextFormField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Enter OTP',
                        prefixIcon: Icon(Icons.lock),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOtp,
                      child: _isLoading ? const CircularProgressIndicator() : const Text('Verify OTP'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isLoading ? null : _resendOtp,
                      child: const Text('Resend OTP'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Optionally, hide register if admin exists (backend now blocks it anyway)
                  // Row(
                  //   mainAxisAlignment: MainAxisAlignment.center,
                  //   children: [
                  //     const Text("Need an admin account?"),
                  //     TextButton(
                  //       onPressed: () {
                  //         Navigator.of(context).pushReplacementNamed('/register');
                  //       },
                  //       child: const Text('Register'),
                  //     ),
                  //   ],
                  // ),
                  // ...existing code for user login form...
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
