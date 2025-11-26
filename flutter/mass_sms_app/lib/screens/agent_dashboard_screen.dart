import 'package:flutter/material.dart';
import '../services/bundle_agent_service.dart';
import '../services/auth_service.dart';
import '../widgets/automation_control_panel.dart';

class AgentDashboardScreen extends StatefulWidget {
  const AgentDashboardScreen({super.key});

  @override
  State<AgentDashboardScreen> createState() => _AgentDashboardScreenState();
}

class _AgentDashboardScreenState extends State<AgentDashboardScreen> {
  final BundleAgentService _agentService = BundleAgentService();
  final List<String> _logs = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _tillController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Listen to logs
    _agentService.logs.listen((log) {
      if (mounted) {
        setState(() {
          _logs.add(log);
          // Auto-scroll to bottom
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
            }
          });
        });
      }
    });
  }

  void _toggleAgent() {
    if (_agentService.isRunning) {
      _agentService.stopAgent();
    } else {
      _agentService.startAgent(tillNumber: _tillController.text.isNotEmpty ? _tillController.text : null);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bundle Agent Dashboard'),
        backgroundColor: _agentService.isRunning ? Colors.green : Colors.grey,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.data_usage),
            tooltip: 'Manage Plans',
            onPressed: () => Navigator.pushNamed(context, '/data-plans'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Status Header
          Container(
            padding: const EdgeInsets.all(16),
            color: _agentService.isRunning ? Colors.green.shade50 : Colors.grey.shade50,
            child: Row(
              children: [
                Icon(
                  _agentService.isRunning ? Icons.check_circle : Icons.stop_circle,
                  color: _agentService.isRunning ? Colors.green : Colors.grey,
                  size: 40,
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _agentService.isRunning ? 'AGENT ACTIVE' : 'AGENT STOPPED',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _agentService.isRunning ? 'Polling for jobs...' : 'Press Start to begin',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Configuration
          if (!_agentService.isRunning)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _tillController,
                decoration: const InputDecoration(
                  labelText: 'Filter by Till Number (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
                ),
                keyboardType: TextInputType.number,
              ),
            ),

          // Automation Control Panel
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: AutomationControlPanel(sellerId: AuthService().userId ?? 1),
          ),

          // Logs Area
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _logs.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      _logs[index],
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
