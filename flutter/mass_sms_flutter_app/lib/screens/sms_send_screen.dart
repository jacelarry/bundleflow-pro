import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SmsSendScreen extends StatefulWidget {
  final ApiService apiService;
  const SmsSendScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  State<SmsSendScreen> createState() => _SmsSendScreenState();
}

class _SmsSendScreenState extends State<SmsSendScreen> {
  final _messageController = TextEditingController();
  final _recipientsController = TextEditingController();
  bool _loading = false;
  String? _result;

  Future<void> _sendSms() async {
    setState(() { _loading = true; _result = null; });
    final recipients = _recipientsController.text.split(',').map((e) => e.trim()).toList();
    final res = await widget.apiService.sendSms(
      message: _messageController.text,
      recipients: recipients,
    );
    setState(() {
      _loading = false;
      _result = res.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send SMS')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _messageController,
              decoration: const InputDecoration(labelText: 'Message'),
              maxLines: 3,
            ),
            TextField(
              controller: _recipientsController,
              decoration: const InputDecoration(labelText: 'Recipients (comma separated)'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _sendSms,
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Send'),
            ),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(_result!),
              ),
          ],
        ),
      ),
    );
  }
}
