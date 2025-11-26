import 'package:flutter/foundation.dart';

class AutomationService extends ChangeNotifier {
  static final AutomationService _instance = AutomationService._internal();
  factory AutomationService() => _instance;
  AutomationService._internal();

  bool _isAutomationActive = false;
  bool _isPaused = false;
  bool _shouldStop = false;
  int _sentCount = 0;
  int _failedCount = 0;
  int _totalContacts = 0;
  int _currentBatch = 1;
  String _currentMessage = '';

  bool get isAutomationActive => _isAutomationActive;
  bool get isPaused => _isPaused;
  bool get shouldStop => _shouldStop;
  int get sentCount => _sentCount;
  int get failedCount => _failedCount;
  int get totalContacts => _totalContacts;
  int get currentBatch => _currentBatch;
  String get currentMessage => _currentMessage;
  double get progress => _totalContacts > 0 ? _sentCount / _totalContacts : 0.0;

  void startAutomation({
    required String message,
    required List<String> phoneNumbers,
  }) {
    _isAutomationActive = true;
    _isPaused = false;
    _shouldStop = false;
    _sentCount = 0;
    _failedCount = 0;
    _totalContacts = phoneNumbers.length;
    _currentBatch = 1;
    _currentMessage = message;
    notifyListeners();
  }

  void pauseAutomation() {
    _isPaused = true;
    notifyListeners();
  }

  void resumeAutomation() {
    _isPaused = false;
    notifyListeners();
  }

  void stopAutomation() {
    _shouldStop = true;
    _isPaused = false;
    notifyListeners();
  }

  void completeAutomation() {
    _isAutomationActive = false;
    _isPaused = false;
    _shouldStop = false;
    notifyListeners();
  }

  void updateProgress({
    required int sent,
    required int failed,
    required int batch,
  }) {
    _sentCount = sent;
    _failedCount = failed;
    _currentBatch = batch;
    notifyListeners();
  }

  void reset() {
    _isAutomationActive = false;
    _isPaused = false;
    _shouldStop = false;
    _sentCount = 0;
    _failedCount = 0;
    _totalContacts = 0;
    _currentBatch = 1;
    _currentMessage = '';
    notifyListeners();
  }
}
