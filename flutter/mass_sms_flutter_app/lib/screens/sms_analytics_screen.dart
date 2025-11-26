import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SmsAnalyticsScreen extends StatefulWidget {
  final ApiService apiService;
  const SmsAnalyticsScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  State<SmsAnalyticsScreen> createState() => _SmsAnalyticsScreenState();
}

class _SmsAnalyticsScreenState extends State<SmsAnalyticsScreen> {
  bool _loading = true;
  List<dynamic> _campaigns = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    setState(() { _loading = true; _error = null; });
    try {
      final campaigns = await widget.apiService.getCampaigns();
      setState(() {
        _campaigns = campaigns;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load analytics.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SMS Analytics')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : ListView.builder(
                  itemCount: _campaigns.length,
                  itemBuilder: (context, index) {
                    final campaign = _campaigns[index];
                    return Card(
                      child: ListTile(
                        title: Text(campaign['name'] ?? 'No Name'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sent: ${campaign['sent'] ?? 'N/A'}'),
                            Text('Delivered: ${campaign['delivered'] ?? 'N/A'}'),
                            Text('Failed: ${campaign['failed'] ?? 'N/A'}'),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
