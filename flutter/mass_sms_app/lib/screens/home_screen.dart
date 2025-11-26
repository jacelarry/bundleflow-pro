import 'package:flutter/material.dart';
import '../services/automation_service.dart';
import '../services/token_service.dart';
import '../services/auth_service.dart';
import 'home_widgets/token_balance_card.dart';
import 'home_widgets/home_menu_card.dart';
import 'home_widgets/automation_status_indicator.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AutomationService _automationService = AutomationService();
  final TokenService _tokenService = TokenService();
  final AuthService _authService = AuthService();

  int _phoneTokenBalance = 0;
  int _apiTokenBalance = 0;
  bool _isLoadingTokens = false;

  @override
  void initState() {
    super.initState();
    _automationService.addListener(_onAutomationUpdate);
    _loadTokenBalance();
  }

  Future<void> _loadTokenBalance() async {
    if (!mounted) return;
    setState(() => _isLoadingTokens = true);
    try {
      Map<String, int> balances;
      if (_authService.isAuthenticated) {
        balances = await _tokenService.fetchAllTokenBalances();
      } else {
        balances = {
          'phone': await _tokenService.getTokens(type: 'phone'),
          'api': await _tokenService.getTokens(type: 'api'),
        };
      }
      if (!mounted) return;
      setState(() {
        _phoneTokenBalance = balances['phone'] ?? 0;
        _apiTokenBalance = balances['api'] ?? 0;
      });
    } catch (e) {
      // Silently fail, just use cached value
      final phone = await _tokenService.getTokens(type: 'phone');
      final api = await _tokenService.getTokens(type: 'api');
      if (!mounted) return;
      setState(() {
        _phoneTokenBalance = phone;
        _apiTokenBalance = api;
      });
    } finally {
      if (mounted) {
        setState(() => _isLoadingTokens = false);
      }
    }
  }

  @override
  void dispose() {
    _automationService.removeListener(_onAutomationUpdate);
    super.dispose();
  }

  void _onAutomationUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  void _toggleAutomation() {
    if (_automationService.isAutomationActive) {
      if (_automationService.isPaused) {
        _automationService.resumeAutomation();
      } else {
        _automationService.pauseAutomation();
      }
    } else {
      // Check if we need to set up automation first
      _startAutomationIfReady();
    }
  }

  void _startAutomationIfReady() async {
    // For now, guide user to quick send to set up the first time
    // In the future, this could load from saved settings
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start Automation'),
        content: const Text(
          'To start automation, you need to:\n'
          '1. Select contacts\n'
          '2. Write your message\n'
          '3. Click Send SMS\n\n'
          'The automation will then run in the background.\n\n'
          'Continue to Quick Send setup?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    
    if (result == true && mounted) {
      _showQuickSendOptions(context);
    }
  }

  void _stopAutomation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop Automation'),
        content: const Text('Are you sure you want to stop the automation?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Stop', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      _automationService.stopAutomation();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'assets/images/app_icon.png',
            fit: BoxFit.contain,
          ),
        ),
        title: const Text('Mass SMS App'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            tooltip: 'Admin Settings',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _authService.logout();
              if (!mounted) return;
              Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TokenBalanceCard(
              phoneTokenBalance: _phoneTokenBalance,
              apiTokenBalance: _apiTokenBalance,
              isLoading: _isLoadingTokens,
              onRefresh: _loadTokenBalance,
              onBuyTokens: () => Navigator.pushNamed(context, '/buy-tokens-v2'),
            ),
            // Menu Grid
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 0.95,
                children: [
            HomeMenuCard(
              icon: Icons.file_upload,
              title: 'Import Excel',
              subtitle: 'Import from Excel file',
              color: Colors.green,
              onTap: () => Navigator.pushNamed(context, '/import-excel'),
            ),
            HomeMenuCard(
              icon: Icons.contacts,
              title: 'Import Contacts',
              subtitle: 'Select from contacts',
              color: Colors.orange,
              onTap: () => Navigator.pushNamed(context, '/import-contacts'),
            ),
            HomeMenuCard(
              icon: Icons.send,
              title: 'Quick Send',
              subtitle: 'Pick contacts & send',
              color: Colors.blue,
              onTap: () => _showQuickSendOptions(context),
            ),
            HomeMenuCard(
              icon: Icons.menu_book,
              title: 'Interactive SMS',
              subtitle: 'Menus & payments',
              color: Colors.indigo,
              onTap: () => Navigator.pushNamed(context, '/interactive-sms'),
            ),
            HomeMenuCard(
              icon: Icons.data_usage,
              title: 'Data Plans',
              subtitle: 'Manage USSD plans',
              color: Colors.pink,
              onTap: () => Navigator.pushNamed(context, '/data-plans'),
            ),
            HomeMenuCard(
              icon: Icons.analytics,
              title: 'Analytics',
              subtitle: 'Revenue & stats',
              color: Colors.deepPurple,
              onTap: () => Navigator.pushNamed(context, '/analytics'),
            ),
            HomeMenuCard(
              icon: Icons.android,
              title: 'Bundle Agent',
              subtitle: 'Run Automation',
              color: Colors.redAccent,
              onTap: () => Navigator.pushNamed(context, '/agent-dashboard'),
            ),
            HomeMenuCard(
              icon: Icons.token,
              title: 'Buy Tokens',
              subtitle: 'Purchase SMS tokens',
              color: Colors.purple,
              onTap: () => Navigator.pushNamed(context, '/buy-tokens'),
            ),
            HomeMenuCard(
              icon: Icons.history,
              title: 'History',
              subtitle: 'View SMS history',
              color: Colors.teal,
              onTap: () => Navigator.pushNamed(context, '/history'),
            ),
            HomeMenuCard(
              icon: Icons.info,
              title: 'About',
              subtitle: 'App information',
              color: Colors.grey,
              onTap: () => _showAboutDialog(context),
            ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AutomationStatusIndicator(
            isActive: _automationService.isAutomationActive,
            isPaused: _automationService.isPaused,
            progress: _automationService.progress,
          ),
          const SizedBox(height: 8),
          if (_automationService.isAutomationActive)
            FloatingActionButton(
              heroTag: 'stop_automation',
              backgroundColor: Colors.red,
              onPressed: _stopAutomation,
              child: const Icon(Icons.stop),
            ),
          const SizedBox(height: 8),
          FloatingActionButton.extended(
            heroTag: 'toggle_automation',
            onPressed: _toggleAutomation,
            backgroundColor: _automationService.isAutomationActive
                ? (_automationService.isPaused ? Colors.green : Colors.orange)
                : Colors.blue,
            icon: Icon(
              _automationService.isAutomationActive
                  ? (_automationService.isPaused ? Icons.play_arrow : Icons.pause)
                  : Icons.power_settings_new,
            ),
            label: Text(
              _automationService.isAutomationActive
                  ? (_automationService.isPaused ? 'Resume' : 'Pause')
                  : 'Automation',
            ),
          ),
        ],
      ),
    );
  }


  void _showQuickSendOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Quick Send',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.contacts, color: Colors.orange, size: 32),
              title: const Text('Import from Contacts'),
              subtitle: const Text('Select from phone contacts'),
              onTap: () async {
                Navigator.pop(context);
                final result = await Navigator.pushNamed(
                  context,
                  '/import-contacts',
                  arguments: {'returnResult': true},
                );
                if (result is List && result.isNotEmpty && mounted) {
                  await Navigator.pushNamed(
                    context,
                    '/choose-method',
                    arguments: {'phoneNumbers': result.cast<String>(), 'requestResult': false},
                  );
                }
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.file_upload, color: Colors.green, size: 32),
              title: const Text('Import from Excel'),
              subtitle: const Text('Select Excel file with numbers'),
              onTap: () async {
                Navigator.pop(context);
                final result = await Navigator.pushNamed(
                  context,
                  '/import-excel',
                  arguments: {'returnResult': true},
                );
                if (result is List && result.isNotEmpty && mounted) {
                  await Navigator.pushNamed(
                    context,
                    '/choose-method',
                    arguments: {'phoneNumbers': result.cast<String>(), 'requestResult': false},
                  );
                }
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Mass SMS App',
      applicationVersion: '1.0.0',
      applicationIcon: Image.asset(
        'assets/images/app_icon.png',
        width: 48,
        height: 48,
      ),
      children: [
        const Text('A powerful app for sending bulk SMS messages.'),
        const SizedBox(height: 8),
        const Text('Features:'),
        const Text('• Import from Excel files'),
        const Text('• Select from contacts'),
        const Text('• Send via phone or API'),
        const Text('• Track history'),
      ],
    );
  }
}
