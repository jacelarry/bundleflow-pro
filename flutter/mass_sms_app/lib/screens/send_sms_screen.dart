import 'package:flutter/material.dart';
import '../services/sms_phone_service.dart';
import '../services/sms_api_service.dart';
import '../services/token_service.dart';
import '../services/sms_background_service.dart';
import '../services/phone_info_service.dart';
import '../services/automation_service.dart';
import '../models/pending_batch.dart';
import '../utils/notification_helper.dart';

class SendSmsScreen extends StatefulWidget {
  const SendSmsScreen({super.key});

  @override
  State<SendSmsScreen> createState() => _SendSmsScreenState();
}

class _SendSmsScreenState extends State<SendSmsScreen> {
  final TextEditingController _messageController = TextEditingController();
  final SmsPhoneService _phoneService = SmsPhoneService();
  final SmsApiService _apiService = SmsApiService();
  final TokenService _tokenService = TokenService();
  final SmsBackgroundService _backgroundService = SmsBackgroundService();
  final PhoneInfoService _phoneInfoService = PhoneInfoService();
  final AutomationService _automationService = AutomationService();

  List<String>? _phoneNumbers;
  String? _method;
  bool _isSending = false;
  bool _isPaused = false;
  bool _shouldStop = false;
  int _sentCount = 0;
  int _failedCount = 0;
  int _currentBatch = 1;
  int _totalBatches = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _phoneNumbers = args?['phoneNumbers'] as List<String>?;
    _method = args?['method'] as String?;
    final presetMessage = args?['message'] as String?;
    if (presetMessage != null && presetMessage.isNotEmpty) {
      _messageController.text = presetMessage;
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendSms() async {
    if (_messageController.text.trim().isEmpty) {
      NotificationHelper.showWarningSnackBar(context, 'Please enter a message');
      return;
    }

    if (_phoneNumbers == null || _phoneNumbers!.isEmpty) {
      // If no contacts, offer to select them now
      final result = await Navigator.pushNamed(
        context,
        '/import-contacts',
        arguments: {'returnResult': true},
      );
      
      if (result is List && result.isNotEmpty) {
        if (mounted) {
          setState(() {
            _phoneNumbers = result.cast<String>();
          });
        }
      } else {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(context, 'No recipients selected');
        }
        return;
      }
    }

    final confirmed = await NotificationHelper.showConfirmDialog(
      context,
      'Confirm Sending',
      'Send SMS to ${_phoneNumbers!.length} recipients via $_method?',
    );

    if (!confirmed) return;

    if (!mounted) return;
    setState(() {
      _isSending = true;
      _sentCount = 0;
      _failedCount = 0;
    });

    try {
      if (_method == 'phone') {
        await _sendViaPhone();
      } else if (_method == 'api') {
        await _sendViaApi();
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(context, 'Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<void> _sendViaPhone() async {
    // Get SMS batch info
    final batchInfo = await _phoneInfoService.getSmsBatchInfo();
    final smsCount = _phoneNumbers!.length;
    final batchSize = batchInfo['batchSize'] as int;
    final batchDelay = batchInfo['batchDelay'] as int;
    final brand = batchInfo['brand'] as String;
    final model = batchInfo['model'] as String;

    // Calculate number of batches
    _totalBatches = (smsCount / batchSize).ceil();

    // Show info about batching
    final confirmed = await NotificationHelper.showConfirmDialog(
      context,
      'Batch Sending',
      'Phone: $brand $model\nBatch Size: $batchSize messages\nDelay: $batchDelay seconds between batches\n\nTotal Messages: $smsCount\nBatches: $_totalBatches\n\nEstimated time: ${((smsCount * 3 + (_totalBatches - 1) * batchDelay) / 60).toStringAsFixed(1)} minutes.\n\nContinue?',
    );
    
    if (!confirmed) {
      setState(() {
        _isSending = false;
      });
      return;
    }

    // Reset control flags
    _shouldStop = false;
    _isPaused = false;
    
    // Start automation service
    _automationService.startAutomation(
      message: _messageController.text,
      phoneNumbers: _phoneNumbers!,
    );
    
    int counter = 0;
    int sent = 0;
    int failed = 0;
    int currentBatch = 1;
    final List<String> failedNumbers = [];

    // Send with pause/resume/stop support
    for (int i = 0; i < _phoneNumbers!.length; i++) {
      // Check automation service state
      _shouldStop = _automationService.shouldStop;
      _isPaused = _automationService.isPaused;
      
      // Check if should stop
      if (_shouldStop) {
        break;
      }

      // Check if paused - wait until resumed
      while (_isPaused && !_shouldStop) {
        await Future.delayed(const Duration(milliseconds: 500));
        _shouldStop = _automationService.shouldStop;
        _isPaused = _automationService.isPaused;
      }

      if (_shouldStop) break;

      final number = _phoneNumbers![i];
      counter++;
      
      try {
        await _phoneService.sendSms(number, _messageController.text);
        sent++;
        
        if (mounted) {
          setState(() {
            _sentCount = sent;
            _currentBatch = currentBatch;
          });
        }
        
        // Update automation service
        _automationService.updateProgress(
          sent: sent,
          failed: failed,
          batch: currentBatch,
        );
        
        // Add a small delay between individual messages (3 seconds)
        if (counter < _phoneNumbers!.length && !_shouldStop) {
          for (int j = 0; j < 30; j++) {
            if (_automationService.shouldStop) {
              _shouldStop = true;
              break;
            }
            _isPaused = _automationService.isPaused;
            while (_isPaused && !_shouldStop) {
              await Future.delayed(const Duration(milliseconds: 500));
              _shouldStop = _automationService.shouldStop;
              _isPaused = _automationService.isPaused;
            }
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }
        
        // If we've reached the batch limit, add longer delay before next batch
        if (counter % batchSize == 0 && counter < _phoneNumbers!.length && !_shouldStop) {
          currentBatch++;
          if (mounted) {
            setState(() {
              _currentBatch = currentBatch;
            });
          }
          
          _automationService.updateProgress(
            sent: sent,
            failed: failed,
            batch: currentBatch,
          );
          
          // Batch delay with pause/stop checks
          for (int j = 0; j < batchDelay * 10; j++) {
            if (_automationService.shouldStop) {
              _shouldStop = true;
              break;
            }
            _isPaused = _automationService.isPaused;
            while (_isPaused && !_shouldStop) {
              await Future.delayed(const Duration(milliseconds: 500));
              _shouldStop = _automationService.shouldStop;
              _isPaused = _automationService.isPaused;
            }
            await Future.delayed(const Duration(milliseconds: 100));
          }
        }
      } catch (e) {
        failed++;
        failedNumbers.add(number);
        if (mounted) {
          setState(() {
            _failedCount = failed;
          });
        }
        _automationService.updateProgress(
          sent: sent,
          failed: failed,
          batch: currentBatch,
        );
      }
    }

    if (mounted) {
      setState(() {
        _sentCount = sent;
        _failedCount = failed;
      });
    }
    
    // Complete automation
    _automationService.completeAutomation();

    if (mounted) {
      final statusMsg = _shouldStop ? 'Stopped' : 'Completed';
      NotificationHelper.showSuccessSnackBar(
        context,
        '$statusMsg - Sent: $_sentCount, Failed: $_failedCount ($currentBatch batches)',
      );
    }
  }

  Future<void> _sendViaApi() async {
    // Check if API is configured
    final isConfigured = await _apiService.isConfigured();
    if (!isConfigured) {
      if (mounted) {
        NotificationHelper.showWarningSnackBar(
          context,
          'Please configure API in Buy Tokens screen',
        );
      }
      return;
    }

    // Calculate required tokens (1 token per SMS)
    final int smsCount = _phoneNumbers!.length;
    final int requiredTokens = smsCount * 1; // each SMS = 1 token
    final int userTokens = await _tokenService.getTokens();

    // Check if user has enough tokens
    if (userTokens < requiredTokens) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(
          context,
          'Not enough tokens! Need $requiredTokens tokens but you have $userTokens. Please buy more tokens.',
        );
      }
      return;
    }

    // Show confirmation with token cost
    final confirmed = await NotificationHelper.showConfirmDialog(
      context,
      'Confirm Token Usage',
      'This will use $requiredTokens tokens to send $smsCount SMS.\nYou will have ${userTokens - requiredTokens} tokens remaining.\n\nContinue?',
    );

    if (!confirmed) {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
      return;
    }

    // Deduct tokens before sending
    final deducted = await _tokenService.useTokens(requiredTokens);
    if (!deducted) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(
          context,
          'Failed to deduct tokens. Please try again.',
        );
      }
      return;
    }

    final result = await _apiService.sendBulkSmsViaApi(
      _phoneNumbers!,
      _messageController.text,
    );

    setState(() {
      _sentCount = result['sent'];
      _failedCount = result['failed'];
    });

    // Refund tokens for failed messages
    if (_failedCount > 0) {
      await _tokenService.addTokens(_failedCount);
    }

    // Save to history
    final batch = PendingBatch(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      message: _messageController.text,
      phoneNumbers: _phoneNumbers!,
      createdAt: DateTime.now(),
      status: 'completed',
      totalContacts: _phoneNumbers!.length,
      sentCount: _sentCount,
      failedCount: _failedCount,
      method: 'api',
    );
    await _backgroundService.savePendingBatch(batch);

    if (mounted) {
      NotificationHelper.showSuccessSnackBar(
        context,
        'Sent: $_sentCount, Failed: $_failedCount',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipientCount = _phoneNumbers?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Send SMS'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _method == 'phone' ? Icons.phone_android : Icons.cloud_upload,
                              color: _method == 'phone' ? Colors.green : Colors.purple,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _method == 'phone' ? 'Phone SMS' : 'API SMS',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Chip(
                          label: Text('$recipientCount recipients'),
                          backgroundColor: Colors.blue[100],
                        ),
                      ],
                    ),
                    if (_method == 'phone')
                      FutureBuilder<Map<String, dynamic>>(
                        future: _phoneInfoService.getSmsBatchInfo(),
                        builder: (context, snapshot) {
                          if (snapshot.hasData) {
                            final batchSize = snapshot.data!['batchSize'] as int;
                            final batchDelay = snapshot.data!['batchDelay'] as int;
                            final brand = snapshot.data!['brand'] as String;
                            final batches = (recipientCount / batchSize).ceil();
                            
                            return Column(
                              children: [
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.batch_prediction,
                                      color: Colors.blue,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$brand: $batchSize per batch, $batchDelay sec delay',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (batches > 1)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Will send in $batches batches. No daily limit!',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ),
                                if (_isSending && _currentBatch > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      'Batch $_currentBatch of $_totalBatches - Sent: $_sentCount',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Message',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _messageController,
                      maxLines: 6,
                      maxLength: 160,
                      decoration: InputDecoration(
                        hintText: 'Type your message here...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        fillColor: Colors.grey[50],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_isSending)
              Card(
                elevation: 2,
                color: Colors.orange[50],
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Sending Progress',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${(_sentCount / recipientCount * 100).toStringAsFixed(1)}%',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: _sentCount / recipientCount,
                        minHeight: 8,
                        backgroundColor: Colors.grey[300],
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.blue),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Sent: $_sentCount / $recipientCount'),
                          if (_failedCount > 0)
                            Text(
                              'Failed: $_failedCount',
                              style: const TextStyle(color: Colors.red),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _isPaused = !_isPaused;
                                });
                              },
                              icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
                              label: Text(_isPaused ? 'Resume' : 'Pause'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isPaused ? Colors.green : Colors.orange,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final confirm = await NotificationHelper.showConfirmDialog(
                                  context,
                                  'Stop Sending',
                                  'Are you sure you want to stop? Sent messages cannot be recalled.',
                                );
                                if (confirm) {
                                  setState(() {
                                    _shouldStop = true;
                                    _isPaused = false;
                                  });
                                }
                              },
                              icon: const Icon(Icons.stop),
                              label: const Text('Stop'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            if (!_isSending)
              ElevatedButton.icon(
                onPressed: _sendSms,
                icon: const Icon(Icons.send),
                label: const Text('Send SMS'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
