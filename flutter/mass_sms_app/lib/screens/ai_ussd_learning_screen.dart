import 'package:flutter/material.dart';
import 'package:telephony/telephony.dart';
import 'dart:async';

class AiUssdLearningScreen extends StatefulWidget {
  @override
  _AiUssdLearningScreenState createState() => _AiUssdLearningScreenState();
}

class _AiUssdLearningScreenState extends State<AiUssdLearningScreen> {
  final Telephony _telephony = Telephony.instance;
  final TextEditingController _ussdController = TextEditingController();
  final List<Map<String, dynamic>> _recordedSteps = [];
  bool _isRecording = false;
  String _currentSessionId = '';
  String _lastResponse = '';
  bool _awaitingInput = false;

  @override
  void initState() {
    super.initState();
  }

  void _startRecording() {
    if (_ussdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please enter a starting USSD code')),
      );
      return;
    }

    setState(() {
      _isRecording = true;
      _recordedSteps.clear();
      _currentSessionId = DateTime.now().millisecondsSinceEpoch.toString();
      _recordedSteps.add({
        'type': 'dial',
        'value': _ussdController.text,
        'timestamp': DateTime.now().toIso8601String(),
      });
    });

    _executeUssd(_ussdController.text);
  }

  Future<void> _executeUssd(String code) async {
    // In a real app, we would hook into the USSD response here.
    // Since standard plugins don't support interactive USSD easily,
    // we'll simulate the "Learning" process for the UI demo.
    // Or we use a specialized USSD service if available.
    
    // For this demo, we'll simulate a response
    setState(() {
      _lastResponse = 'Simulated USSD Response for $code\n\n1. Buy Data\n2. Buy Minutes\n3. Check Balance';
      _awaitingInput = true;
    });
  }

  void _sendInput(String input) {
    setState(() {
      _recordedSteps.add({
        'type': 'input',
        'value': input,
        'timestamp': DateTime.now().toIso8601String(),
        'previous_response': _lastResponse, // Store what we saw before acting
      });
      _awaitingInput = false;
    });

    // Simulate next response
    Future.delayed(Duration(seconds: 1), () {
      setState(() {
        _lastResponse = 'You selected $input.\n\n1. Daily\n2. Weekly\n3. Monthly';
        _awaitingInput = true;
      });
    });
  }

  void _finishRecording() {
    setState(() {
      _isRecording = false;
    });

    // Analyze and generate signature
    final signature = _generateSignature();
    
    // Return result
    Navigator.pop(context, {
      'ussdCode': _ussdController.text, // Base code
      'type': 'advanced',
      'suggestedName': 'Learned Bundle ${_recordedSteps.length} steps',
      'signature': signature,
    });
  }

  Map<String, dynamic> _generateSignature() {
    // Convert recorded steps into a replayable signature
    return {
      'steps': _recordedSteps,
      'complexity': _recordedSteps.length,
      'created_at': DateTime.now().toIso8601String(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('AI USSD Learning'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.purple.shade50,
            child: Column(
              children: [
                Icon(Icons.auto_awesome, size: 48, color: Colors.purple),
                SizedBox(height: 8),
                Text(
                  'Teach BundleFlow how to buy a bundle',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Dial the code and navigate the menu. We will record your steps.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),

          // Input Area
          if (!_isRecording)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TextField(
                    controller: _ussdController,
                    decoration: InputDecoration(
                      labelText: 'Starting USSD Code',
                      hintText: '*544#',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.dialpad),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _startRecording,
                    icon: Icon(Icons.fiber_manual_record),
                    label: Text('Start Recording'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, 50),
                    ),
                  ),
                ],
              ),
            ),

          // Recording Area
          if (_isRecording)
            Expanded(
              child: Column(
                children: [
                  // Screen Simulation
                  Expanded(
                    child: Container(
                      margin: EdgeInsets.all(16),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey),
                      ),
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'USSD Session',
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                          ),
                          Divider(color: Colors.green),
                          Expanded(
                            child: SingleChildScrollView(
                              child: Text(
                                _lastResponse,
                                style: TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 16),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Input Controls
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            enabled: _awaitingInput,
                            decoration: InputDecoration(
                              hintText: 'Enter option (e.g. 1)',
                              border: OutlineInputBorder(),
                            ),
                            onSubmitted: _awaitingInput ? _sendInput : null,
                          ),
                        ),
                        SizedBox(width: 16),
                        ElevatedButton(
                          onPressed: _awaitingInput ? () {} : null, // Bind to text field value
                          child: Text('Send'),
                        ),
                      ],
                    ),
                  ),

                  // Steps Preview
                  Container(
                    height: 100,
                    color: Colors.grey.shade100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.all(8),
                      itemCount: _recordedSteps.length,
                      itemBuilder: (context, index) {
                        final step = _recordedSteps[index];
                        return Container(
                          margin: EdgeInsets.only(right: 8),
                          padding: EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                step['type'] == 'dial' ? Icons.dialpad : Icons.touch_app,
                                size: 16,
                                color: Colors.purple,
                              ),
                              Text(
                                step['value'],
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // Finish Button
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ElevatedButton.icon(
                      onPressed: _finishRecording,
                      icon: Icon(Icons.check),
                      label: Text('Finish & Save'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        minimumSize: Size(double.infinity, 50),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
