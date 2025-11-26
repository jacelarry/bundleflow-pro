import 'package:flutter/material.dart';
import '../services/sms_background_service.dart';
import '../models/pending_batch.dart';
import '../utils/notification_helper.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final SmsBackgroundService _backgroundService = SmsBackgroundService();
  List<PendingBatch> _batches = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final batches = await _backgroundService.getAllPendingBatches();
      setState(() {
        _batches = batches.reversed.toList(); // Show newest first
      });
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(context, 'Error loading history: $e');
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteBatch(PendingBatch batch) async {
    final confirmed = await NotificationHelper.showConfirmDialog(
      context,
      'Delete Batch',
      'Are you sure you want to delete this batch?',
    );

    if (confirmed) {
      try {
        await _backgroundService.deleteBatch(batch.id);
        await _loadHistory();
        if (mounted) {
          NotificationHelper.showSuccessSnackBar(context, 'Batch deleted');
        }
      } catch (e) {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(context, 'Error deleting batch: $e');
        }
      }
    }
  }

  Future<void> _clearAllHistory() async {
    if (_batches.isEmpty) return;

    final confirmed = await NotificationHelper.showConfirmDialog(
      context,
      'Clear All History',
      'Are you sure you want to delete all history?',
    );

    if (confirmed) {
      try {
        await _backgroundService.clearAllBatches();
        await _loadHistory();
        if (mounted) {
          NotificationHelper.showSuccessSnackBar(context, 'History cleared');
        }
      } catch (e) {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(context, 'Error clearing history: $e');
        }
      }
    }
  }

  void _showBatchDetails(PendingBatch batch) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      _getStatusIcon(batch.status),
                      color: _getStatusColor(batch.status),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Batch Details',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _formatDate(batch.createdAt),
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                _buildDetailRow('Status', batch.status.toUpperCase()),
                _buildDetailRow('Method', batch.method.toUpperCase()),
                _buildDetailRow('Total Recipients', '${batch.totalContacts}'),
                _buildDetailRow('Sent', '${batch.sentCount}', Colors.green),
                _buildDetailRow('Failed', '${batch.failedCount}', Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Message:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(batch.message),
                ),
                const SizedBox(height: 16),
                Text(
                  'Recipients (${batch.phoneNumbers.length}):',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: batch.phoneNumbers.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.teal,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        title: Text(batch.phoneNumbers[index]),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, [Color? valueColor]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? Colors.black87,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SMS History'),
        backgroundColor: Colors.teal,
        actions: [
          if (_batches.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearAllHistory,
              tooltip: 'Clear All',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadHistory,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _batches.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.history,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No SMS history yet',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _batches.length,
                  itemBuilder: (context, index) {
                    final batch = _batches[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(batch.status),
                          child: Icon(
                            _getStatusIcon(batch.status),
                            color: Colors.white,
                          ),
                        ),
                        title: Text(
                          batch.message.length > 50
                              ? '${batch.message.substring(0, 50)}...'
                              : batch.message,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(_formatDate(batch.createdAt)),
                            Text(
                              'Sent: ${batch.sentCount}/${batch.totalContacts} • ${batch.method.toUpperCase()}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteBatch(batch),
                        ),
                        onTap: () => _showBatchDetails(batch),
                      ),
                    );
                  },
                ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'completed':
        return Icons.check_circle;
      case 'pending':
        return Icons.pending;
      case 'failed':
        return Icons.error;
      default:
        return Icons.info;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
