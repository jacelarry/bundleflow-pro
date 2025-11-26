import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../services/automation_service.dart';
import 'home_widgets/automation_status_indicator.dart';

class BingwaDashboardScreen extends StatefulWidget {
  final ApiService apiService;
  const BingwaDashboardScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  State<BingwaDashboardScreen> createState() => _BingwaDashboardScreenState();
}

class _BingwaDashboardScreenState extends State<BingwaDashboardScreen> {
  bool _isDark = true;
  Map<String, dynamic>? _balances;
  Map<String, dynamic>? _stats;
  List<dynamic>? _transactions;
  bool _loading = true;
  String? _error;
  final AutomationService _automationService = AutomationService();

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
    _automationService.addListener(_onAutomationUpdate);
  }

  @override
  void dispose() {
    _automationService.removeListener(_onAutomationUpdate);
    super.dispose();
  }

  void _onAutomationUpdate() {
    if (mounted) setState(() {});
  }

  void _toggleAutomation() {
    if (_automationService.isAutomationActive) {
      if (_automationService.isPaused) {
        _automationService.resumeAutomation();
      } else {
        _automationService.pauseAutomation();
      }
    } else {
      // Starting bundles automation - placeholder behavior for now
      _automationService.startAutomation(message: '', phoneNumbers: []);
    }
  }

  void _stopAutomation() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop Automation'),
        content: const Text('Are you sure you want to stop the automation?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Stop', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      _automationService.stopAutomation();
    }
  }

  Future<void> _fetchDashboardData() async {
    setState(() { _loading = true; _error = null; });
    try {
      final balances = await widget.apiService.getBalances();
      final stats = await widget.apiService.getTransactionStats();
      final transactions = await widget.apiService.getRecentTransactions();
      setState(() {
        _balances = balances;
        _stats = stats;
        _transactions = transactions;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load dashboard.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = _isDark ? ThemeData.dark() : ThemeData.light();
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              // Replace with your logo asset
              Image.asset('assets/logo.png', height: 32),
              const SizedBox(width: 8),
              const Text('Bingwa Sokoni'),
            ],
          ),
          actions: [
            IconButton(
              icon: Icon(_isDark ? Icons.light_mode : Icons.dark_mode),
              onPressed: () => setState(() => _isDark = !_isDark),
              tooltip: 'Switch Theme',
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _fetchDashboardData,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
                    : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Balances Section
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _balanceCard('Airtime', 'KES ${_balances?['airtime'] ?? '--'}', Icons.phone_android, Colors.blue),
                            // Make Token card tappable: navigate to Token Top Up screen
                            InkWell(
                              onTap: () {
                                Navigator.pushNamed(context, '/buy-tokens-v2');
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: _balanceCard('Token', _balances?['token']?.toString() ?? '--', Icons.bolt, Colors.green),
                            ),
                            _balanceCard('Commission', 'KES ${_balances?['commission'] ?? '--'}', Icons.account_balance_wallet, Colors.teal),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Quick Actions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _quickAction(Icons.shopping_cart, 'Buy Bundle', () {
                              // TODO: Navigate to bundle purchase page
                            }),
                            // No Top Up button, just show current airtime
                            _quickAction(Icons.help_outline, 'Help', () {
                              // TODO: Navigate to help/support page
                            }),
                          ],
                        ),
                        const SizedBox(height: 20),
                        // Transaction Overview
                        Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _statCard('Completed', _stats?['completed']?.toString() ?? '--', Icons.check_circle, Colors.green),
                                _statCard('Pending', _stats?['pending']?.toString() ?? '--', Icons.hourglass_empty, Colors.orange),
                                _statCard('Failed', _stats?['failed']?.toString() ?? '--', Icons.error, Colors.red),
                                _statCard('Success Rate', (_stats?['successRate'] != null ? '${_stats!['successRate']}%' : '--'), Icons.trending_up, Colors.blue),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Recent Transactions
                        Text('Recent Transactions', style: Theme.of(context).textTheme.titleLarge),
                        ..._recentTransactions(),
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
            FloatingActionButton(
              heroTag: 'toggle_automation_bundles',
              onPressed: _toggleAutomation,
              backgroundColor: _automationService.isAutomationActive
                  ? (_automationService.isPaused ? Colors.green : Colors.orange)
                  : Colors.blue,
              child: Icon(
                _automationService.isAutomationActive
                    ? (_automationService.isPaused ? Icons.play_arrow : Icons.pause)
                    : Icons.power_settings_new,
              ),
            ),
            const SizedBox(height: 8),
            if (_automationService.isAutomationActive)
              GestureDetector(
                onTap: _stopAutomation,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2))],
                  ),
                  child: const Icon(Icons.stop, color: Colors.white, size: 20),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _balanceCard(String label, String value, IconData icon, Color color) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: color.withOpacity(0.1),
      child: Container(
        width: 100,
        height: 100,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
            Text(label, style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: Colors.grey.shade300,
            child: Icon(icon, color: Colors.black),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  List<Widget> _recentTransactions() {
    if (_transactions == null) return [];
    return _transactions!.map((tx) => Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(child: Text(tx['name'][0])),
        title: Text(tx['name']),
        subtitle: Text(tx['time']),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(label: Text(tx['status']), backgroundColor: tx['status'] == 'Completed' ? Colors.green : Colors.red),
            Text(tx['amount'], style: TextStyle(color: tx['status'] == 'Completed' ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    )).toList();
  }
}
