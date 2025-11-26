import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sms_menu.dart';
import 'mpesa_service.dart';

class InteractiveSmsService {
  static final InteractiveSmsService _instance = InteractiveSmsService._internal();
  factory InteractiveSmsService() => _instance;
  InteractiveSmsService._internal();

  static const String _menusKey = 'interactive_sms_menus';
  static const String _interactionsKey = 'sms_interactions';
  
  final MpesaService _mpesaService = MpesaService();

  // Save menus
  Future<void> saveMenu(SmsMenu menu) async {
    final prefs = await SharedPreferences.getInstance();
    final menus = await getAllMenus();
    
    // Remove existing menu with same ID
    menus.removeWhere((m) => m.id == menu.id);
    menus.add(menu);
    
    final menusJson = menus.map((m) => m.toJson()).toList();
    await prefs.setString(_menusKey, jsonEncode(menusJson));
  }

  Future<List<SmsMenu>> getAllMenus() async {
    final prefs = await SharedPreferences.getInstance();
    final menusString = prefs.getString(_menusKey);
    
    if (menusString == null || menusString.isEmpty) {
      return [];
    }
    
    final List<dynamic> menusJson = jsonDecode(menusString);
    final menus = menusJson.map((json) => SmsMenu.fromJson(json)).toList();
    
    // Clean URL-encoded data from existing menus (one-time migration)
    bool needsUpdate = false;
    final cleanedMenus = menus.map((menu) {
      final hasEncoding = menu.headerMessage.contains('+') || 
                          menu.footerMessage.contains('+') ||
                          menu.options.any((o) => o.description.contains('+') || o.details.contains('+'));
      
      if (hasEncoding) {
        needsUpdate = true;
        return SmsMenu(
          id: menu.id,
          name: menu.name,
          headerMessage: Uri.decodeComponent(menu.headerMessage.replaceAll('+', ' ')),
          options: menu.options.map((o) => SmsMenuOption(
            id: o.id,
            optionNumber: o.optionNumber,
            description: Uri.decodeComponent(o.description.replaceAll('+', ' ')),
            details: Uri.decodeComponent(o.details.replaceAll('+', ' ')),
            price: o.price,
          )).toList(),
          footerMessage: Uri.decodeComponent(menu.footerMessage.replaceAll('+', ' ')),
          tillNumber: menu.tillNumber,
          createdAt: menu.createdAt,
        );
      }
      return menu;
    }).toList();
    
    // Save cleaned menus back
    if (needsUpdate) {
      final cleanedJson = cleanedMenus.map((m) => m.toJson()).toList();
      await prefs.setString(_menusKey, jsonEncode(cleanedJson));
    }
    
    return cleanedMenus;
  }

  Future<SmsMenu?> getMenuById(String id) async {
    final menus = await getAllMenus();
    try {
      return menus.firstWhere((m) => m.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<void> deleteMenu(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final menus = await getAllMenus();
    menus.removeWhere((m) => m.id == id);
    
    final menusJson = menus.map((m) => m.toJson()).toList();
    await prefs.setString(_menusKey, jsonEncode(menusJson));
  }

  // Save interactions
  Future<void> saveInteraction(SmsInteraction interaction) async {
    final prefs = await SharedPreferences.getInstance();
    final interactions = await getAllInteractions();
    
    // Remove existing interaction with same ID
    interactions.removeWhere((i) => i.id == interaction.id);
    interactions.add(interaction);
    
    final interactionsJson = interactions.map((i) => i.toJson()).toList();
    await prefs.setString(_interactionsKey, jsonEncode(interactionsJson));
  }

  Future<List<SmsInteraction>> getAllInteractions() async {
    final prefs = await SharedPreferences.getInstance();
    final interactionsString = prefs.getString(_interactionsKey);
    
    if (interactionsString == null || interactionsString.isEmpty) {
      return [];
    }
    
    final List<dynamic> interactionsJson = jsonDecode(interactionsString);
    return interactionsJson.map((json) => SmsInteraction.fromJson(json)).toList();
  }

  Future<List<SmsInteraction>> getInteractionsByPhone(String phoneNumber) async {
    final interactions = await getAllInteractions();
    return interactions.where((i) => i.phoneNumber == phoneNumber).toList();
  }

  Future<SmsInteraction?> getPendingInteraction(String phoneNumber) async {
    final interactions = await getInteractionsByPhone(phoneNumber);
    try {
      return interactions.firstWhere(
        (i) => i.status == 'pending' || i.status == 'option_selected',
      );
    } catch (e) {
      return null;
    }
  }

  // Handle incoming SMS responses
  Future<String?> handleIncomingSms(String phoneNumber, String message) async {
    // Stateless check: Look for ANY menu that has this option
    // This supports "reply a thousand times" without needing a prior session
    final menus = await getAllMenus();
    
    SmsMenuOption? selectedOption;
    SmsMenu? matchedMenu;

    for (final menu in menus) {
      for (final option in menu.options) {
        if (option.optionNumber.trim() == message.trim()) {
          selectedOption = option;
          matchedMenu = menu;
          break;
        }
      }
      if (selectedOption != null) break;
    }

    if (selectedOption == null || matchedMenu == null) {
      return null; // No match found
    }

    // Create a new interaction record for tracking
    final interaction = await createInteraction(phoneNumber, matchedMenu.id);
    
    // Update interaction
    final updatedInteraction = interaction.copyWith(
      selectedOption: selectedOption.id,
      status: 'option_selected',
      updatedAt: DateTime.now(),
    );
    await saveInteraction(updatedInteraction);

    // Trigger STK Push immediately
    await triggerStkPush(
      phoneNumber: phoneNumber,
      option: selectedOption,
      interactionId: interaction.id,
    );

    // Return response message (optional, if we want to reply via SMS)
    return buildStkPushMessage(selectedOption, matchedMenu.tillNumber);
  }

  String buildStkPushMessage(SmsMenuOption option, String tillNumber) {
    return 'Please check your phone for M-Pesa STK Push to pay KES ${option.price} for ${option.description}.';
  }

  // Trigger M-Pesa STK Push
  Future<Map<String, dynamic>> triggerStkPush({
    required String phoneNumber,
    required SmsMenuOption option,
    required String interactionId,
  }) async {
    try {
      final result = await _mpesaService.triggerBackendStkPush(
        phoneNumber: phoneNumber,
        amount: option.price,
        accountReference: option.details,
        transactionDesc: option.description,
      );

      if (result['success'] == true) {
        final interaction = (await getAllInteractions())
            .firstWhere((i) => i.id == interactionId);
        
        final updated = interaction.copyWith(
          status: 'payment_sent',
          paymentReference: result['checkoutRequestId'] ?? 'STK_SENT',
          updatedAt: DateTime.now(),
        );
        await saveInteraction(updated);
      }

      return result;
    } catch (e) {
      print('Error triggering STK: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  // Create a new interaction when menu is sent
  Future<SmsInteraction> createInteraction(String phoneNumber, String menuId) async {
    final interaction = SmsInteraction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      phoneNumber: phoneNumber,
      menuId: menuId,
      status: 'pending',
    );
    
    await saveInteraction(interaction);
    return interaction;
  }

  // Clean up expired interactions (older than 24 hours)
  Future<void> cleanupExpiredInteractions() async {
    final interactions = await getAllInteractions();
    final now = DateTime.now();
    
    for (final interaction in interactions) {
      if (interaction.status == 'pending' || interaction.status == 'option_selected') {
        final age = now.difference(interaction.createdAt);
        if (age.inHours >= 24) {
          final expired = interaction.copyWith(
            status: 'expired',
            updatedAt: now,
          );
          await saveInteraction(expired);
        }
      }
    }
  }

  // Get statistics
  Future<Map<String, int>> getStatistics() async {
    final interactions = await getAllInteractions();
    
    return {
      'total': interactions.length,
      'pending': interactions.where((i) => i.status == 'pending').length,
      'option_selected': interactions.where((i) => i.status == 'option_selected').length,
      'completed': interactions.where((i) => i.status == 'completed').length,
      'expired': interactions.where((i) => i.status == 'expired').length,
    };
  }
}
