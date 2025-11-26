import 'package:flutter/material.dart';
import '../models/automation_control.dart';
import '../services/automation_control_service.dart';

class AutomationControlPanel extends StatefulWidget {
  final int sellerId;

  const AutomationControlPanel({Key? key, required this.sellerId}) : super(key: key);

  @override
  _AutomationControlPanelState createState() => _AutomationControlPanelState();
}

class _AutomationControlPanelState extends State<AutomationControlPanel> {
  final AutomationControlService _service = AutomationControlService();
  AutomationControl? _control;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() => _isLoading = true);
    try {
      final control = await _service.getStatus(widget.sellerId);
      setState(() {
        _control = control;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return Center(child: CircularProgressIndicator());
    if (_control == null) return Center(child: Text('Failed to load status'));

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Automation Control',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                _buildStatusBadge(_control!.status),
              ],
            ),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  icon: Icons.play_arrow,
                  label: 'Start',
                  color: Colors.green,
                  onPressed: _control!.status == AutomationStatus.RUNNING
                      ? null
                      : () => _startAutomation(),
                ),
                _buildActionButton(
                  icon: Icons.pause,
                  label: 'Pause',
                  color: Colors.orange,
                  onPressed: _control!.status != AutomationStatus.RUNNING
                      ? null
                      : () => _pauseAutomation(),
                ),
                _buildActionButton(
                  icon: Icons.stop,
                  label: 'Stop',
                  color: Colors.red,
                  onPressed: _control!.status == AutomationStatus.STOPPED
                      ? null
                      : () => _showStopDialog(),
                ),
              ],
            ),
            if (_control!.scheduledStart != null || _control!.scheduledStop != null)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Divider(),
                    Text('Schedule:', style: TextStyle(fontWeight: FontWeight.bold)),
                    if (_control!.scheduledStart != null)
                      Text('Start: ${_formatDate(_control!.scheduledStart!)}'),
                    if (_control!.scheduledStop != null)
                      Text('Stop: ${_formatDate(_control!.scheduledStop!)}'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(AutomationStatus status) {
    Color color;
    String label;

    switch (status) {
      case AutomationStatus.RUNNING:
        color = Colors.green;
        label = 'RUNNING';
        break;
      case AutomationStatus.PAUSED:
        color = Colors.orange;
        label = 'PAUSED';
        break;
      case AutomationStatus.STOPPED:
        color = Colors.red;
        label = 'STOPPED';
        break;
      case AutomationStatus.SCHEDULED_STOP:
        color = Colors.purple;
        label = 'SCHEDULED STOP';
        break;
      case AutomationStatus.EMERGENCY_STOP:
        color = Colors.red.shade900;
        label = 'EMERGENCY STOP';
        break;
      case AutomationStatus.GRACEFUL_STOP:
        color = Colors.blue;
        label = 'STOPPING...';
        break;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onPressed,
  }) {
    return Column(
      children: [
        ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            shape: CircleBorder(),
            padding: EdgeInsets.all(16),
            disabledBackgroundColor: Colors.grey.shade300,
          ),
          child: Icon(icon, size: 28),
        ),
        SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: onPressed != null ? Colors.black87 : Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Future<void> _startAutomation() async {
    try {
      await _service.start(widget.sellerId);
      _loadStatus();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start: $e')),
      );
    }
  }

  Future<void> _pauseAutomation() async {
    try {
      await _service.pause(widget.sellerId);
      _loadStatus();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pause: $e')),
      );
    }
  }

  Future<void> _showStopDialog() async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Stop Automation'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.stop_circle, color: Colors.blue),
              title: Text('Graceful Stop'),
              subtitle: Text('Finish current tasks then stop'),
              onTap: () {
                Navigator.pop(context);
                _stopAutomation(StopMode.GRACEFUL);
              },
            ),
            ListTile(
              leading: Icon(Icons.stop, color: Colors.red),
              title: Text('Immediate Stop'),
              subtitle: Text('Stop right now'),
              onTap: () {
                Navigator.pop(context);
                _stopAutomation(StopMode.IMMEDIATE);
              },
            ),
            ListTile(
              leading: Icon(Icons.warning, color: Colors.red.shade900),
              title: Text('Emergency Stop'),
              subtitle: Text('Cancel all pending tasks'),
              onTap: () {
                Navigator.pop(context);
                _stopAutomation(StopMode.EMERGENCY);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _stopAutomation(StopMode mode) async {
    try {
      await _service.stop(widget.sellerId, mode);
      _loadStatus();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to stop: $e')),
      );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
