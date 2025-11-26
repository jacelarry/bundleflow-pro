import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/token_service.dart';
import '../services/auth_service.dart';
import '../utils/notification_helper.dart';

class BuyTokensScreenV2 extends StatefulWidget {
  const BuyTokensScreenV2({super.key});

  @override
  State<BuyTokensScreenV2> createState() => _BuyTokensScreenV2State();
}

class _BuyTokensScreenV2State extends State<BuyTokensScreenV2> {
  final TokenService _tokenService = TokenService();
  final AuthService _authService = AuthService();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  int _currentTokens = 0;
  bool _isLoading = false;
  bool _isFetchingBalance = false;

  String _selectedTokenType = 'phone';

  final List<Map<String, dynamic>> _packages = [
    {'tokens': 100, 'amount': 15, 'label': '100 units'},
    {'tokens': 250, 'amount': 25, 'label': '250 units'},
    {'tokens': 600, 'amount': 55, 'label': '600 units'},
    {'tokens': 1000, 'amount': 100, 'label': '1,000 units'},
    {'tokens': -1, 'amount': 40, 'label': '1 day unlimited'},
    {'tokens': -2, 'amount': 250, 'label': '7 days unlimited'},
  ];

  @override
  void initState() {
    super.initState();
    _loadTokenBalance();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadTokenBalance() async {
    setState(() {
      _isFetchingBalance = true;
    });

    try {
      int balance;
      if (_authService.isAuthenticated) {
        balance = await _tokenService.fetchTokensFromBackend(type: _selectedTokenType);
      } else {
        balance = await _tokenService.getTokens(type: _selectedTokenType);
      }
      setState(() {
        _currentTokens = balance;
      });
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(context, 'Error loading balance: $e');
      }
    } finally {
      setState(() {
        _isFetchingBalance = false;
      });
    }
  }

  Future<void> _purchaseTokens(int amount) async {
    if (_phoneController.text.isEmpty) {
      NotificationHelper.showWarningSnackBar(context, 'Please enter M-Pesa phone number');
      return;
    }

    if (!_authService.isAuthenticated) {
      NotificationHelper.showErrorSnackBar(context, 'Please login to purchase tokens');
      return;
    }

    setState(() {
      _isLoading = true;
    });
    try {
      final response = await _tokenService.purchaseTokens(
        phoneNumber: _phoneController.text.trim(),
        amount: amount,
        type: _selectedTokenType,
      );

      if (mounted) {
        NotificationHelper.showSuccessSnackBar(
          context,
          'M-Pesa STK Push sent! Check your phone.',
        );

        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Payment Initiated'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Check your phone for M-Pesa payment prompt.'),
                const SizedBox(height: 16),
                Text('Amount: KES $amount'),
                Text('Token Type: ${_selectedTokenType == 'api' ? 'API SMS' : 'Phone SMS'}'),
                if (response['CheckoutRequestID'] != null)
                  Text('Request ID: ${response['CheckoutRequestID']}'),
                const SizedBox(height: 16),
                const Text(
                  'Tokens will be credited automatically after payment.',
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _loadTokenBalance();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(context, 'Purchase failed: $e');
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _purchaseCustomAmount() async {
    final amount = int.tryParse(_amountController.text);
    if (amount == null || amount < 10) {
      NotificationHelper.showWarningSnackBar(context, 'Please enter a valid amount (minimum 10 KES)');
      return;
    }
    await _purchaseTokens(amount);
  }

  Future<void> _confirmPurchase(int amount, String label, [String subtitle = '']) async {
    if (!_authService.isAuthenticated) {
      final login = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Login required'),
          content: const Text('You need to login to purchase tokens. Go to login now?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Login')),
          ],
        ),
      );
      if (login == true) Navigator.of(context).pushNamed('/login');
      return;
    }

    // Show purchase bottom sheet with payment method and phone input
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0B0C0E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final TextEditingController localPhone = TextEditingController(text: _phoneController.text);
        String paymentMethod = 'mpesa';
        bool enableConfirm() => paymentMethod == 'mpesa' ? (localPhone.text.trim().length >= 7) : true;

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: StatefulBuilder(builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Purchase Token', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white)),
                  const SizedBox(height: 8),
                  Text(subtitle.isNotEmpty ? '$label · $subtitle' : '$label', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  Text('KES $amount', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  const Text('Payment Method', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Airtime'),
                        selected: paymentMethod == 'airtime',
                        onSelected: (v) => setModalState(() { paymentMethod = 'airtime'; }),
                        backgroundColor: Colors.grey[800],
                        selectedColor: Colors.grey[700],
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('M-Pesa'),
                        selected: paymentMethod == 'mpesa',
                        onSelected: (v) => setModalState(() { paymentMethod = 'mpesa'; }),
                        backgroundColor: Colors.grey[800],
                        selectedColor: Colors.blueGrey[700],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('M-Pesa Number', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: localPhone,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: '07xxxxxxxx or 01xxxxxxxx',
                      hintStyle: const TextStyle(color: Colors.white24),
                      prefixIcon: const Icon(Icons.phone, color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF0D0E10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.white12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: enableConfirm() ? () async {
                            // copy phone back and close
                            _phoneController.text = localPhone.text.trim();
                            Navigator.pop(context);
                            await _purchaseTokens(amount);
                          } : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: enableConfirm() ? const Color(0xFF1E88E5) : Colors.grey,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Confirm Purchase'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            );
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Token Top Up'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isFetchingBalance ? null : _loadTokenBalance,
          ),
        ],
      ),
      backgroundColor: const Color(0xFF0F1115),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top balance card (dark)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1C20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Available Tokens', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$_currentTokens units', style: const TextStyle(color: Colors.green, fontSize: 20, fontWeight: FontWeight.bold)),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: const [
                          Text('Unlimited active', style: TextStyle(color: Colors.white60, fontSize: 12)),
                          SizedBox(height: 4),
                          Text('7h 20m left', style: TextStyle(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text('Available Packages', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            // Packages list styled as cards with right-side rounded Buy button
            Column(
              children: _packages.map((package) {
                final label = package['label'] as String;
                final amount = package['amount'] as int;
                final tokens = package['tokens'] as int;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF16171A),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0,3))],
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(label, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 6),
                              Text(tokens >= 0 ? 'Non-expiry' : (tokens == -1 ? 'Unlimited daily' : 'Unlimited for period'), style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              const SizedBox(height: 6),
                              Text('KES $amount', style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 84,
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _isLoading || !_authService.isAuthenticated ? null : () => _confirmPurchase(
                              amount,
                              label,
                              tokens >= 0 ? 'Non-expiry' : (tokens == -1 ? 'Unlimited daily' : 'Unlimited for period'),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E88E5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                              shadowColor: Colors.black87,
                              elevation: 4,
                            ),
                            child: const Text('Buy', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 16),

            // Custom Amount Input (kept below)
            const SizedBox(height: 8),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'M-Pesa Phone Number',
                hintText: '254712345678',
                prefixIcon: const Icon(Icons.phone),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: const Color(0xFF0C0D0F),
                hintStyle: const TextStyle(color: Colors.white38),
                labelStyle: const TextStyle(color: Colors.white70),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Amount (KES)',
                hintText: 'Enter amount',
                prefixIcon: const Icon(Icons.money),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: const Color(0xFF0C0D0F),
                hintStyle: const TextStyle(color: Colors.white38),
                labelStyle: const TextStyle(color: Colors.white70),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isLoading || !_authService.isAuthenticated ? null : _purchaseCustomAmount,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E88E5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Purchase Custom Amount'),
            ),
            const SizedBox(height: 24),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
