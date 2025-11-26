import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'mpesa_payment_screen.dart';
import 'campaigns_screen.dart';
import 'sms_send_screen.dart';

class HomeTabbedScreen extends StatefulWidget {
  final ApiService apiService;
  const HomeTabbedScreen({Key? key, required this.apiService}) : super(key: key);

  @override
  State<HomeTabbedScreen> createState() => _HomeTabbedScreenState();
}

class _HomeTabbedScreenState extends State<HomeTabbedScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [];

  @override
  void initState() {
    super.initState();
    _pages.addAll([
      BingwaDashboardScreen(apiService: widget.apiService),
      SmsSendScreen(apiService: widget.apiService),
      CampaignsScreen(apiService: widget.apiService),
      SmsAnalyticsScreen(apiService: widget.apiService),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bingwa Sokoni & Mass SMS')),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'Bundles',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sms),
            label: 'Mass SMS',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.campaign),
            label: 'Campaigns',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.analytics),
            label: 'Analytics',
          ),
        ],
      ),
    );
  }
}
