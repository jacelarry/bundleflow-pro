import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CampaignsScreen extends StatefulWidget {
  final ApiService apiService;
  const CampaignsScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  bool _loading = true;
  List<dynamic> _campaigns = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchCampaigns();
  }

  Future<void> _fetchCampaigns() async {
    setState(() { _loading = true; _error = null; });
    try {
      final campaigns = await widget.apiService.getCampaigns();
      setState(() {
        _campaigns = campaigns;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load campaigns.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SMS Campaigns')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red)))
              : ListView.builder(
                  itemCount: _campaigns.length,
                  itemBuilder: (context, index) {
                    final campaign = _campaigns[index];
                    return ListTile(
                      title: Text(campaign['name'] ?? 'No Name'),
                      subtitle: Text('Status: ${campaign['status'] ?? 'Unknown'}'),
                    );
                  },
                ),
    );
  }
}
