import 'package:flutter/material.dart';

class ChooseMethodScreen extends StatefulWidget {
  const ChooseMethodScreen({super.key});

  @override
  State<ChooseMethodScreen> createState() => _ChooseMethodScreenState();
}

class _ChooseMethodScreenState extends State<ChooseMethodScreen> {
  List<String>? _phoneNumbers;
  Map<String, dynamic>? _extraArgs; // Extra arguments to pass to send-sms

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is List<String>) {
      _phoneNumbers = args;
      _extraArgs = null;
    } else if (args is Map<String, dynamic>) {
      _phoneNumbers = (args['phoneNumbers'] as List<dynamic>?)?.cast<String>();
      // Extract extra args like message, menuId, isInteractive
      _extraArgs = Map<String, dynamic>.from(args)
        ..remove('phoneNumbers')
        ..remove('requestResult');
    } else {
      _phoneNumbers = null;
      _extraArgs = null;
    }
  }

  void _chooseMethod(String method) {
    if (_phoneNumbers == null || _phoneNumbers!.isEmpty) {
      // Guide user to select contacts first
      _pickFromContacts();
      return;
    }

    // Always navigate forward to send-sms, never return result
    final args = {
      'phoneNumbers': _phoneNumbers,
      'method': method,
    };
    
    // Add extra arguments if any
    if (_extraArgs != null && _extraArgs!.isNotEmpty) {
      args.addAll(_extraArgs!);
    }
    
    Navigator.pushNamed(
      context,
      '/send-sms',
      arguments: args,
    );
  }

  Future<void> _pickFromContacts() async {
    final result = await Navigator.pushNamed(
      context,
      '/import-contacts',
      arguments: {'returnResult': true},
    );
    if (!mounted) return;
    if (result is List) {
      setState(() {
        _phoneNumbers = result.cast<String>();
      });
    }
  }

  Future<void> _importFromExcel() async {
    final result = await Navigator.pushNamed(
      context,
      '/import-excel',
      arguments: {'returnResult': true},
    );
    if (!mounted) return;
    if (result is List) {
      setState(() {
        _phoneNumbers = result.cast<String>();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final phoneCount = _phoneNumbers?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Sending Method'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if ((_phoneNumbers == null || _phoneNumbers!.isEmpty))
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(Icons.contacts, color: Colors.orange),
                          SizedBox(width: 8),
                          Text(
                            'No recipients selected',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text('Pick contacts or import from Excel to continue.'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: _pickFromContacts,
                            icon: const Icon(Icons.contact_page),
                            label: const Text('Select Contacts'),
                          ),
                          const SizedBox(width: 12),
                          OutlinedButton.icon(
                            onPressed: _importFromExcel,
                            icon: const Icon(Icons.file_upload),
                            label: const Text('Import Excel'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Icon(
                      Icons.message,
                      size: 64,
                      color: Colors.blue,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Choose How to Send',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$phoneCount recipients ready',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildMethodCard(
              title: 'Phone SMS',
              subtitle: 'Send using your phone\'s SMS app',
              icon: Icons.phone_android,
              color: Colors.green,
              pros: [
                'Free to send',
                'Uses your SIM card',
                'No API setup needed',
              ],
              cons: [
                'Manual confirmation needed',
                'Slower for bulk messages',
                'Limited by carrier',
              ],
              onTap: () => _chooseMethod('phone'),
            ),
            const SizedBox(height: 16),
            _buildMethodCard(
              title: 'API SMS',
              subtitle: 'Send using SMS API service',
              icon: Icons.cloud_upload,
              color: Colors.purple,
              pros: [
                'Automatic sending',
                'Fast bulk delivery',
                'Professional delivery',
              ],
              cons: [
                'Requires API key',
                'Uses tokens/credits',
                'May have costs',
              ],
              onTap: () => _chooseMethod('api'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required List<String> pros,
    required List<String> cons,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 40, color: color),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: Colors.grey[400]),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.check_circle, size: 16, color: Colors.green[700]),
                            const SizedBox(width: 4),
                            const Text(
                              'Pros:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                        ...pros.map((pro) => Padding(
                              padding: const EdgeInsets.only(left: 20, top: 2),
                              child: Text('• $pro', style: const TextStyle(fontSize: 11)),
                            )),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info, size: 16, color: Colors.orange[700]),
                            const SizedBox(width: 4),
                            const Text(
                              'Cons:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                        ...cons.map((con) => Padding(
                              padding: const EdgeInsets.only(left: 20, top: 2),
                              child: Text('• $con', style: const TextStyle(fontSize: 11)),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
