import 'package:flutter/material.dart';
import '../services/api_service.dart';

class MpesaPaymentScreen extends StatefulWidget {
  final ApiService apiService;
  const MpesaPaymentScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  State<MpesaPaymentScreen> createState() => _MpesaPaymentScreenState();
}

class _MpesaPaymentScreenState extends State<MpesaPaymentScreen> {
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _accountRefController = TextEditingController();
  final _descController = TextEditingController();
  bool _loading = false;
  String? _result;

  Future<void> _pay() async {
    setState(() { _loading = true; _result = null; });
    final res = await widget.apiService.stkPush(
      phone: _phoneController.text,
      amount: int.tryParse(_amountController.text) ?? 0,
      accountRef: _accountRefController.text,
      transactionDesc: _descController.text,
    );
    setState(() {
      _loading = false;
      _result = res.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mpesa Payment')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
            ),
            TextField(
              controller: _amountController,
              decoration: const InputDecoration(labelText: 'Amount'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _accountRefController,
              decoration: const InputDecoration(labelText: 'Account Reference'),
            ),
            TextField(
              controller: _descController,
              decoration: const InputDecoration(labelText: 'Transaction Description'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loading ? null : _pay,
              child: _loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Pay'),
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
