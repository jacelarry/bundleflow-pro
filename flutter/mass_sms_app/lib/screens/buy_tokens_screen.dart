import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/token_service.dart';
import '../utils/notification_helper.dart';

class BuyTokensScreen extends StatefulWidget {
  const BuyTokensScreen({super.key});

  @override
  State<BuyTokensScreen> createState() => _BuyTokensScreenState();
}

class _BuyTokensScreenState extends State<BuyTokensScreen> {
  final TokenService _tokenService = TokenService();
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _apiUrlController = TextEditingController();
  
  int _currentTokens = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadTokenInfo();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _apiUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadTokenInfo() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final tokens = await _tokenService.getTokens();
      final apiKey = await _tokenService.getApiKey();
      final apiUrl = await _tokenService.getApiUrl();

      setState(() {
        _currentTokens = tokens;
        _apiKeyController.text = apiKey ?? '';
        _apiUrlController.text = apiUrl ?? '';
      });
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(context, 'Error loading tokens: $e');
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveApiCredentials() async {
    if (_apiKeyController.text.isEmpty || _apiUrlController.text.isEmpty) {
      NotificationHelper.showWarningSnackBar(
        context,
        'Please enter both API Key and URL',
      );
      return;
    }

    try {
      await _tokenService.saveApiKey(_apiKeyController.text);
      await _tokenService.saveApiUrl(_apiUrlController.text);

      if (mounted) {
        NotificationHelper.showSuccessSnackBar(
          context,
          'Custom API credentials saved successfully',
        );
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(context, 'Error saving credentials: $e');
      }
    }
  }

  Future<void> _showPaymentMethodDialog(String packageName, String price) async {
    await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Purchase $packageName'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Price: $price',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Select Payment Method:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.phone_android, color: Colors.green),
              title: const Text('Airtime'),
              subtitle: const Text('Pay using airtime balance'),
              tileColor: Colors.green.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              onTap: () async {
                Navigator.pop(context);
                final simData = await _showSimSelectionDialog();
                if (simData != null && mounted) {
                  await _confirmPurchase(packageName, price, 'airtime', simData);
                }
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: Colors.blue),
              title: const Text('M-Pesa'),
              subtitle: const Text('Pay via M-Pesa STK Push'),
              tileColor: Colors.blue.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              onTap: () async {
                Navigator.pop(context);
                final phoneNumber = await _showMpesaPhoneDialog();
                if (phoneNumber != null && mounted) {
                  await _confirmPurchase(packageName, price, 'mpesa', phoneNumber);
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<String?> _showSimSelectionDialog() async {
    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select SIM Card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Text('1', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              title: const Text('SIM 1'),
              subtitle: const Text('Primary SIM'),
              tileColor: Colors.grey.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              onTap: () => Navigator.pop(context, 'SIM 1'),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  shape: BoxShape.circle,
                ),
                child: const Text('2', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              title: const Text('SIM 2'),
              subtitle: const Text('Secondary SIM'),
              tileColor: Colors.grey.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              onTap: () => Navigator.pop(context, 'SIM 2'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<String?> _showMpesaPhoneDialog() async {
    final TextEditingController phoneController = TextEditingController();
    
    return await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('M-Pesa Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter M-Pesa Phone Number',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Only Safaricom lines supported (0700-0799, 0110-0115)',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: InputDecoration(
                hintText: '0712345678 or 0110123456',
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'You will receive an STK push on this number',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final phone = phoneController.text.trim();
              if (phone.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter phone number')),
                );
                return;
              }
              
              // Strict Safaricom validation: 07XX or 01XX only
              // Safaricom prefixes: 0700-0799, 0110-0115
              final safaricomPattern = RegExp(r'^(07[0-9]{8}|011[0-5][0-9]{6})$');
              
              if (!safaricomPattern.hasMatch(phone)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Invalid Safaricom number. Use 07XXXXXXXX (0700-0799) or 01XXXXXXXX (0110-0115)'),
                    duration: Duration(seconds: 4),
                  ),
                );
                return;
              }
              
              Navigator.pop(context, phone);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmPurchase(String packageName, String price, String paymentMethod, String paymentDetails) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Purchase'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConfirmRow('Package', packageName),
            const SizedBox(height: 8),
            _buildConfirmRow('Price', price),
            const SizedBox(height: 8),
            _buildConfirmRow(
              'Payment',
              paymentMethod == 'airtime' ? 'Airtime' : 'M-Pesa',
            ),
            const SizedBox(height: 8),
            _buildConfirmRow(
              paymentMethod == 'airtime' ? 'SIM Card' : 'Phone Number',
              paymentDetails,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Confirm Purchase'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      _processPurchase(packageName, price, paymentMethod, paymentDetails);
    }
  }

  Widget _buildConfirmRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    );
  }

  Future<void> _processPurchase(String packageName, String price, String paymentMethod, String paymentDetails) async {
    if (paymentMethod == 'airtime') {
      // Process airtime payment
      await _processAirtimePayment(packageName, price, paymentDetails);
    } else {
      // Process M-Pesa payment
      await _processMpesaPayment(packageName, price, paymentDetails);
    }
  }

  Future<void> _processAirtimePayment(String packageName, String price, String simCard) async {
    // Extract amount from price string (e.g., "Ksh 25" -> "25")
    final amount = price.replaceAll(RegExp(r'[^0-9]'), '');
    
    // Your M-PESA number for receiving airtime transfers
    const recipientNumber = '0728258408';
    
    // Build USSD code for airtime transfer: *140*recipientNumber*amount#
    final ussdCode = '*140*$recipientNumber*$amount#';
    
    // Show instruction dialog
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Airtime Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'To complete your purchase:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.dialpad, color: Colors.orange.shade700, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'USSD Code:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    ussdCode,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('Steps:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildStep('1', 'Tap "Dial Now" below'),
            _buildStep('2', 'Confirm the airtime transfer on your phone'),
            _buildStep('3', 'Send screenshot of confirmation to support'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.blue.shade700),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Your tokens will be credited after payment confirmation',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.phone),
            label: const Text('Dial Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
          ),
        ],
      ),
    );

    if (proceed == true && mounted) {
      try {
        final Uri ussdUri = Uri(scheme: 'tel', path: ussdCode);
        
        if (await canLaunchUrl(ussdUri)) {
          await launchUrl(ussdUri);
          
          if (mounted) {
            NotificationHelper.showSuccessSnackBar(
              context,
              'Dialer opened. Complete the airtime transfer on your phone.',
            );
          }
        } else {
          throw 'Could not launch dialer';
        }
      } catch (e) {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(
            context,
            'Error opening dialer. Please dial $ussdCode manually.',
          );
        }
      }
    }
  }

  Widget _buildStep(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                number,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }

  Future<void> _processMpesaPayment(String packageName, String price, String phoneNumber) async {
    // Show processing dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Processing M-Pesa payment...'),
          ],
        ),
      ),
    );

    // Simulate payment processing
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      Navigator.pop(context); // Close processing dialog
      
      NotificationHelper.showSuccessSnackBar(
        context,
        'M-Pesa STK push sent to $phoneNumber. Check your phone.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buy Tokens'),
        backgroundColor: Colors.purple,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 4,
                    color: Colors.purple[50],
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.token,
                            size: 64,
                            color: Colors.purple,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Current Balance',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$_currentTokens',
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.purple,
                            ),
                          ),
                          const Text(
                            'tokens',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Buy SMS Packages',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTokenPackage(
                          units: '250 units',
                          duration: 'No Expiry',
                          price: 'Ksh 25',
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTokenPackage(
                          units: 'Unlimited',
                          duration: '24 hours',
                          price: 'Ksh 45',
                          color: Colors.orange,
                          popular: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTokenPackage(
                          units: 'Unlimited',
                          duration: '7 days',
                          price: 'Ksh 200',
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildTokenPackage(
                          units: 'Unlimited',
                          duration: '30 days',
                          price: 'Ksh 350',
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(thickness: 2),
                  const SizedBox(height: 24),
                  const Text(
                    'API Configuration',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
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
                            'API URL',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _apiUrlController,
                            decoration: InputDecoration(
                              hintText: 'https://your-sms-api.com/send',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor: Colors.grey[50],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'API Key',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _apiKeyController,
                            obscureText: true,
                            decoration: InputDecoration(
                              hintText: 'Enter your API key',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              filled: true,
                              fillColor: Colors.grey[50],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _saveApiCredentials,
                            icon: const Icon(Icons.save),
                            label: const Text('Save API Credentials'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple,
                              minimumSize: const Size(double.infinity, 48),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildTokenPackage({
    required String units,
    required String duration,
    required String price,
    required Color color,
    bool popular = false,
  }) {
    return Card(
      elevation: popular ? 6 : 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: popular
            ? BorderSide(color: color, width: 2)
            : BorderSide(color: Colors.grey.shade200, width: 1),
      ),
      child: InkWell(
        onTap: () => _showPaymentMethodDialog('$units - $duration', price),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (popular)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'POPULAR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (popular) const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.sms_outlined, size: 28, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                units,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                duration,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  price,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
