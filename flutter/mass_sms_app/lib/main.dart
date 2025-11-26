import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/import_excel_screen.dart';
import 'screens/import_contacts_screen.dart';
import 'screens/choose_method_screen.dart';
import 'screens/send_sms_screen.dart';
import 'screens/buy_tokens_screen.dart';
import 'screens/buy_tokens_screen_v2.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/interactive_sms_screen.dart';
import 'screens/agent_dashboard_screen.dart';
import 'screens/data_plans_manager_screen.dart';
import 'screens/analytics_dashboard_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'services/auth_service.dart';
import 'services/sms_listener_service.dart';

import 'services/background_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize auth service
  final authService = AuthService();
  await authService.initialize();

  // Initialize Background Service (24/7 execution)
  try {
    await BackgroundService().initialize();
    print('Background Service Initialized');
  } catch (e) {
    print('Failed to init Background Service: $e');
  }

  // Initialize SMS listener
  try {
    final smsListener = SmsListenerService();
    await smsListener.initialize();
  } catch (e) {
    print('Failed to init SMS listener: $e');
  }
  
  runApp(MyApp(isAuthenticated: authService.isAuthenticated));
}

class MyApp extends StatelessWidget {
  final bool isAuthenticated;
  
  const MyApp({super.key, required this.isAuthenticated});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mass SMS App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: isAuthenticated ? const HomeScreen() : const LoginScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/import-excel': (context) => const ImportExcelScreen(),
        '/import-contacts': (context) => const ImportContactsScreen(),
        '/choose-method': (context) => const ChooseMethodScreen(),
        '/send-sms': (context) => const SendSmsScreen(),
        '/buy-tokens': (context) => const BuyTokensScreenV2(),
        '/buy-tokens-v2': (context) => const BuyTokensScreenV2(),
        '/buy-tokens-old': (context) => const BuyTokensScreen(),
        '/history': (context) => const HistoryScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/interactive-sms': (context) => const InteractiveSmsMenuScreen(),
        '/agent-dashboard': (context) => const AgentDashboardScreen(),
        '/data-plans': (context) => DataPlansManagerScreen(),
        '/analytics': (context) => AnalyticsDashboardScreen(),
      },
    );
  }
}

