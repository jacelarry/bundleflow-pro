import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactsService {
  static final ContactsService _instance = ContactsService._internal();
  factory ContactsService() => _instance;
  ContactsService._internal();

  // Cache contacts to avoid reloading - limited size for memory efficiency
  List<Contact>? _cachedContacts;
  DateTime? _lastLoadTime;
  static const Duration _cacheExpiry = Duration(minutes: 5);
  static const int _maxCacheSize = 100000; // Increased limit for large contact lists

  Future<bool> requestPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  Future<List<Contact>> getAllContacts({bool forceRefresh = false}) async {
    try {
      // Return cached contacts if still valid
      if (!forceRefresh && 
          _cachedContacts != null && 
          _lastLoadTime != null &&
          DateTime.now().difference(_lastLoadTime!) < _cacheExpiry) {
        return _cachedContacts!;
      }

      if (!await FlutterContacts.requestPermission(readonly: true)) {
        throw Exception('Contacts permission denied');
      }

      // Only fetch minimal data - just names and phone numbers (much faster, less RAM)
      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
        withThumbnail: false,
        withAccounts: false,
        withGroups: false,
        deduplicateProperties: true,
      );

      // Filter out contacts without phone numbers to reduce list size
      final filteredContacts = contacts.where((contact) => contact.phones.isNotEmpty).toList();
      
      // Limit cache size for low-memory devices
      final contactsToCache = filteredContacts.length > _maxCacheSize
          ? filteredContacts.sublist(0, _maxCacheSize)
          : filteredContacts;
      
      // Cache the results
      _cachedContacts = contactsToCache;
      _lastLoadTime = DateTime.now();
      
      return filteredContacts;
    } catch (e) {
      throw Exception('Error loading contacts: $e');
    }
  }

  void clearCache() {
    _cachedContacts = null;
    _lastLoadTime = null;
  }

  Future<List<String>> getPhoneNumbersFromContacts(List<Contact> contacts) async {
    final List<String> phoneNumbers = [];

    for (var contact in contacts) {
      for (var phone in contact.phones) {
        String number = phone.number.replaceAll(RegExp(r'[^0-9+]'), '');
        if (number.isNotEmpty) {
          // Convert numbers starting with '07' to '2547...'
          if (number.startsWith('07')) {
            number = '254${number.substring(1)}';
          }
          // Optionally, handle numbers starting with '7' (without leading 0)
          else if (number.startsWith('7') && number.length == 9) {
            number = '254$number';
          }
          phoneNumbers.add(number);
        }
      }
    }

    return phoneNumbers;
  }

  Future<List<Contact>> searchContacts(String query) async {
    try {
      final allContacts = await getAllContacts(forceRefresh: false);
      
      if (query.isEmpty) {
        return allContacts;
      }

      return allContacts.where((contact) {
        final name = contact.displayName.toLowerCase();
        final searchQuery = query.toLowerCase();
        return name.contains(searchQuery);
      }).toList();
    } catch (e) {
      throw Exception('Error searching contacts: $e');
    }
  }

  String getContactDisplayName(Contact contact) {
    if (contact.displayName.isNotEmpty) {
      return contact.displayName;
    }
    return 'Unknown Contact';
  }

  List<String> getContactPhoneNumbers(Contact contact) {
    return contact.phones.map((phone) => phone.number).toList();
  }
}
