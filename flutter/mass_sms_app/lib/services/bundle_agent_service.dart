import 'dart:async';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'automation_control_service.dart';
import '../models/automation_control.dart';

class BundleAgentService {
  static final BundleAgentService _instance = BundleAgentService._internal();
  factory BundleAgentService() => _instance;
  BundleAgentService._internal();

  final AutomationControlService _controlService = AutomationControlService();
  Timer? _pollTimer;
  Timer? _heartbeatTimer;
  bool _isRunning = false;
  String? _deviceId;
  String? _deviceName;
  int? _sellerId; // Assigned by backend or user
  
  // Stream controller for logs
  final _logController = StreamController<String>.broadcast();
  Stream<String> get logs => _logController.stream;

  bool get isRunning => _isRunning;

  Future<void> initialize() async {
    await _getDeviceInfo();
    _log('Agent initialized. Device: $_deviceName ($_deviceId)');
  }

  Future<void> startAgent({int? sellerId}) async {
    if (_isRunning) return;
    
    _sellerId = sellerId ?? 1; // Default to 1 if not provided
    
    // Check automation status first
    try {
      final control = await _controlService.getStatus(_sellerId!);
      if (control.status == AutomationStatus.STOPPED || 
          control.status == AutomationStatus.EMERGENCY_STOP) {
        _log('Cannot start: Automation is ${control.status}');
        return;
      }
    } catch (e) {
      _log('Warning: Could not check status. Starting anyway...');
    }

    _isRunning = true;
    _log('Agent started. Polling for jobs...');
    
    // Register device
    await _registerDevice();

    // Start Heartbeat (every 30s)
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) => _sendHeartbeat());

    // Start Polling (every 5s)
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      await _loop();
    });
  }

  void stopAgent() {
    _pollTimer?.cancel();
    _heartbeatTimer?.cancel();
    _isRunning = false;
    _log('Agent stopped.');
  }

  Future<void> _loop() async {
    if (!_isRunning) return;

    try {
      // 1. Check Control Status
      final control = await _controlService.getStatus(_sellerId!);
      if (control.status == AutomationStatus.PAUSED) {
        _log('Agent PAUSED. Waiting...');
        return;
      }
      if (control.status == AutomationStatus.STOPPED || 
          control.status == AutomationStatus.EMERGENCY_STOP) {
        _log('Stop signal received.');
        stopAgent();
        return;
      }

      // 2. Check for Jobs
      await _checkAndProcessJobs();

    } catch (e) {
      _log('Loop error: $e');
    }
  }

  Future<void> _checkAndProcessJobs() async {
    try {
      // Fetch pending jobs for this agent
      final jobs = await _fetchPendingJobs();
      
      if (jobs.isEmpty) return;

      _log('Found ${jobs.length} jobs. Processing sequentially...');

      // SEQUENTIAL processing to prevent USSD collisions
      for (final job in jobs) {
        if (!_isRunning) break;
        
        await _processJob(job); // Wait for each job to complete
        
        // Add 2-second buffer between jobs for safety
        if (_isRunning && jobs.indexOf(job) < jobs.length - 1) {
          _log('Buffer delay before next job...');
          await Future.delayed(const Duration(seconds: 2));
        }
      }
    } catch (e) {
      _log('Error checking jobs: $e');
    }
  }

  Future<void> _processJob(Map<String, dynamic> job) async {
    final id = job['id'];
    final msisdn = job['clientPhone'];
    final ussdPlan = job['ussdPlan'];
    final ussdCode = ussdPlan['ussdCode'];
    final ussdType = ussdPlan['ussdType'] ?? 'simple'; // simple, normal, advanced
    
    _log('Processing Job #$id: $msisdn ($ussdType USSD)');

    try {
      // Replace placeholders
      final finalCode = ussdCode.replaceAll('*pn*', msisdn).replaceAll('*PN*', msisdn);

      // Execute USSD
      _log('Dialing: $finalCode');
      await _dialUssd(finalCode);
      
      // SMART DELAY based on USSD type to prevent collisions
      int waitTime;
      switch (ussdType) {
        case 'simple':
          waitTime = 3; // 3 seconds for simple USSD (background execution)
          break;
        case 'normal':
          waitTime = 8; // 8 seconds for normal USSD (menu-based)
          break;
        case 'advanced':
          waitTime = 15; // 15 seconds for advanced USSD (multi-step)
          break;
        default:
          waitTime = 5; // Default fallback
      }
      
      _log('Waiting ${waitTime}s for $ussdType USSD to complete...');
      await Future.delayed(Duration(seconds: waitTime));

      // Update Job Status
      await _updateJobStatus(id, 'COMPLETED', {
        'executedCode': finalCode,
        'ussdType': ussdType,
        'executionTime': waitTime,
      });
      _log('Job #$id COMPLETED after ${waitTime}s.');

    } catch (e) {
      _log('Failed Job #$id: $e');
      await _updateJobStatus(id, 'FAILED', {'error': e.toString()});
    }
  }

  Future<void> _dialUssd(String code) async {
    final encoded = code.replaceAll('#', '%23');
    final uri = Uri.parse('tel:$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      throw 'Could not launch USSD';
    }
  }

  // --- API Helpers ---

  Future<String> get _baseUrl async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('api_url') ?? 'http://10.0.2.2:3000'; // Default to emulator localhost
  }

  Future<List<Map<String, dynamic>>> _fetchPendingJobs() async {
    try {
      final baseUrl = await _baseUrl;
      final response = await http.get(
        Uri.parse('$baseUrl/transactions/pending?agentId=$_deviceId'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      _log('API Error (fetchJobs): $e');
    }
    return [];
  }

  Future<void> _updateJobStatus(String id, String status, Map<String, dynamic> meta) async {
    try {
      final baseUrl = await _baseUrl;
      await http.post(
        Uri.parse('$baseUrl/transactions/$id/status'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'status': status,
          'meta': meta,
        }),
      );
    } catch (e) {
      _log('API Error (updateStatus): $e');
    }
  }

  Future<void> _registerDevice() async {
    try {
      final baseUrl = await _baseUrl;
      await http.post(
        Uri.parse('$baseUrl/agents/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'deviceId': _deviceId,
          'name': _deviceName,
          'sellerId': _sellerId,
        }),
      );
      _log('Device registered successfully.');
    } catch (e) {
      _log('API Error (register): $e');
    }
  }

  Future<void> _sendHeartbeat() async {
    try {
      final baseUrl = await _baseUrl;
      await http.post(
        Uri.parse('$baseUrl/agents/heartbeat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'deviceId': _deviceId,
          'batteryLevel': 100, // TODO: Use battery_plus
          'networkStatus': 'WIFI', // TODO: Use connectivity_plus
        }),
      );
    } catch (e) {
      // Silent fail for heartbeat
    }
  }

  Future<void> _getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final androidInfo = await deviceInfo.androidInfo;
      _deviceId = androidInfo.id;
      _deviceName = '${androidInfo.brand} ${androidInfo.model}';
    } else {
      _deviceId = 'unknown';
      _deviceName = 'Generic Device';
    }
  }

  void _log(String message) {
    final timestamp = DateTime.now().toIso8601String().split('T')[1].substring(0, 8);
    _logController.add('[$timestamp] $message');
    print('BundleAgent: $message');
  }
  
  void dispose() {
    _logController.close();
    _pollTimer?.cancel();
    _heartbeatTimer?.cancel();
  }
}
