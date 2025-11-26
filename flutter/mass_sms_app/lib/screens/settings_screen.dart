import 'package:flutter/material.dart';
import '../services/sms_provider_config.dart';
import '../services/token_service.dart';
import '../services/auth_service.dart';
import '../utils/notification_helper.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SmsProviderConfig _providerConfig = SmsProviderConfig();
  final TokenService _tokenService = TokenService();
  final AuthService _authService = AuthService();
  final TextEditingController _atApiKeyController = TextEditingController();
  final TextEditingController _atUsernameController = TextEditingController();
  final TextEditingController _tokenController = TextEditingController();
  
  ApiSmsProvider _selectedApiProvider = ApiSmsProvider.africastalking;
  bool _isLoading = false;
  // Developer mode is now always enabled for admins
  int _currentTokens = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    
    try {
      _selectedApiProvider = await _providerConfig.getApiProvider();
      
      // Load Africa's Talking credentials
      final creds = await _providerConfig.getAfricasTalkingCredentials();
      _atApiKeyController.text = creds['apiKey'] ?? '';
      _atUsernameController.text = creds['username'] ?? '';
      
      // Load current tokens
      _currentTokens = await _tokenService.getTokens();
      
      setState(() {});
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveApiProvider(ApiSmsProvider provider) async {
    await _providerConfig.setApiProvider(provider);
    setState(() => _selectedApiProvider = provider);
    
    if (mounted) {
      NotificationHelper.showSnackBar(
        context,
        'API provider changed to: ${_providerConfig.getApiProviderName(provider)}',
      );
    }
  }

  Future<void> _saveAfricasTalkingCredentials() async {
    if (_atApiKeyController.text.isEmpty || _atUsernameController.text.isEmpty) {
      NotificationHelper.showSnackBar(
        context,
        'Please enter both API Key and Username',
        isError: true,
      );
      return;
    }

    await _providerConfig.saveAfricasTalkingCredentials(
      _atApiKeyController.text,
      _atUsernameController.text,
    );

    if (mounted) {
      NotificationHelper.showSnackBar(
        context,
        'Africa\'s Talking credentials saved successfully',
      );
    }
  }

  Future<void> _clearAfricasTalkingCredentials() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Credentials'),
        content: const Text('Are you sure you want to clear Africa\'s Talking credentials?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _providerConfig.clearAfricasTalkingCredentials();
      _atApiKeyController.clear();
      _atUsernameController.clear();
      
      if (mounted) {
        NotificationHelper.showSnackBar(
          context,
          'Africa\'s Talking credentials cleared',
        );
      }
    }
  }

  // Developer mode tap is no longer needed; always enabled for admins

  Future<void> _setTokensManually() async {
    final value = int.tryParse(_tokenController.text);
    if (value == null || value < 0) {
      NotificationHelper.showSnackBar(
        context,
        'Please enter a valid number',
        isError: true,
      );
      return;
    }

    await _tokenService.setTokens(value);
    _currentTokens = value;
    _tokenController.clear();
    setState(() {});
    
    if (mounted) {
      NotificationHelper.showSnackBar(
        context,
        'Tokens set to: $value',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SMS Settings'),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Phone Method Info
                  _buildSectionHeader('Phone SMS Method', Icons.phone_android),
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    'Phone SMS opens your default SMS app with the message pre-filled. This ensures compatibility and allows you to review before sending.',
                  ),
                  const SizedBox(height: 8),
                  Card(
                    elevation: 2,
                    child: ListTile(
                      leading: Icon(Icons.check_circle, color: Colors.green.shade600),
                      title: const Text(
                        'SMS App (URL Launcher)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text('Opens default SMS app (most compatible)'),
                    ),
                  ),

                  const Divider(height: 40),

                  // API Method Section
                  _buildSectionHeader('API SMS Provider', Icons.cloud),
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    'Choose which API service to use when sending via API method.',
                  ),
                  const SizedBox(height: 16),
                  
                  ...ApiSmsProvider.values.map((provider) => 
                    _buildProviderRadioTile(
                      title: _providerConfig.getApiProviderName(provider),
                      subtitle: _getApiProviderDescription(provider),
                      value: provider,
                      groupValue: _selectedApiProvider,
                      onChanged: (value) => _saveApiProvider(value!),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Africa's Talking Credentials
                  if (_selectedApiProvider == ApiSmsProvider.africastalking) ...[
                    _buildSectionHeader('Africa\'s Talking Credentials', Icons.vpn_key),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: _atUsernameController,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        hintText: 'Enter your Africa\'s Talking username',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: _atApiKeyController,
                      decoration: const InputDecoration(
                        labelText: 'API Key',
                        hintText: 'Enter your Africa\'s Talking API key',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.key),
                      ),
                      obscureText: true,
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _saveAfricasTalkingCredentials,
                            icon: const Icon(Icons.save),
                            label: const Text('Save Credentials'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: _clearAfricasTalkingCredentials,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Clear'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    _buildInfoCard(
                      'Get your API credentials from https://account.africastalking.com',
                      icon: Icons.info_outline,
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Developer Mode Section
                  ...[
                    _buildSectionHeader('🔧 Developer Mode', Icons.code),
                    const SizedBox(height: 12),
                    Card(
                      elevation: 3,
                      color: Colors.orange.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.account_balance_wallet, color: Colors.orange.shade700),
                                const SizedBox(width: 8),
                                Text(
                                  'Current Tokens: $_currentTokens',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _tokenController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Set Token Amount',
                                hintText: 'Enter number of tokens',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.edit),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: _setTokensManually,
                                icon: const Icon(Icons.save),
                                label: const Text('Set Tokens'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'ℹ️ This is for testing only. In production, tokens are purchased.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],

                  // How It Works
                  _buildSectionHeader('How It Works', Icons.lightbulb_outline),
                  const SizedBox(height: 12),
                  _buildHowItWorksCard(),
                  
                  const SizedBox(height: 32),

                  // Account Section
                  if (_authService.isAuthenticated) ...[
                    _buildSectionHeader('Account', Icons.person),
                    const SizedBox(height: 12),
                    Card(
                      elevation: 2,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.email),
                            title: const Text('Email'),
                            subtitle: Text(_authService.userEmail ?? 'Not available'),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.logout, color: Colors.red),
                            title: const Text(
                              'Logout',
                              style: TextStyle(color: Colors.red),
                            ),
                            onTap: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('Logout'),
                                  content: const Text('Are you sure you want to logout?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(context, true),
                                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                                      child: const Text('Logout'),
                                    ),
                                  ],
                                ),
                              );
                              
                              if (confirm == true && mounted) {
                                await _authService.logout();
                                if (mounted) {
                                  Navigator.of(context).pushNamedAndRemoveUntil(
                                    '/login',
                                    (route) => false,
                                  );
                                }
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    const SizedBox(height: 32),
                  ],

                  // Agent Section
                  _buildSectionHeader('Bundle Agent', Icons.android),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 2,
                    child: ListTile(
                      leading: const Icon(Icons.dashboard, color: Colors.green),
                      title: const Text('Agent Dashboard'),
                      subtitle: const Text('Manage automated bundle purchases'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        Navigator.pushNamed(context, '/agent-dashboard');
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Version and developer/admin area always visible for admins
                  ...[
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.grey.shade400,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Version 1.0.0',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mass SMS App',
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor, size: 28),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(String text, {IconData icon = Icons.info}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.blue.shade700, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProviderRadioTile<T>({
    required String title,
    required String subtitle,
    required T value,
    required T groupValue,
    required ValueChanged<T?> onChanged,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: RadioListTile<T>(
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(subtitle),
        value: value,
        groupValue: groupValue,
        onChanged: onChanged,
        activeColor: Theme.of(context).primaryColor,
      ),
    );
  }

  String _getApiProviderDescription(ApiSmsProvider provider) {
    switch (provider) {
      case ApiSmsProvider.africastalking:
        return 'Professional SMS gateway for Africa';
      case ApiSmsProvider.custom:
        return 'Use your own SMS API (configured in Buy Tokens)';
    }
  }

  Widget _buildHowItWorksCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHowItWorksItem(
              '1',
              'Phone Method',
              'Opens your SMS app with pre-filled messages. Compatible with all Android devices.',
            ),
            const SizedBox(height: 12),
            _buildHowItWorksItem(
              '2',
              'API Methods',
              'Africa\'s Talking for professional bulk SMS, or use your custom API endpoint.',
            ),
            const SizedBox(height: 12),
            _buildHowItWorksItem(
              '3',
              'Token System',
              'API method requires tokens (1 token = 1 SMS). Configure in Buy Tokens screen.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHowItWorksItem(String number, String title, String description) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: Theme.of(context).primaryColor,
          child: Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _atApiKeyController.dispose();
    _atUsernameController.dispose();
    _tokenController.dispose();
    super.dispose();
  }
}
