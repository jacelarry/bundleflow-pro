import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import '../services/contacts_service.dart';
import '../utils/notification_helper.dart';

class ImportContactsScreen extends StatefulWidget {
  const ImportContactsScreen({super.key});

  @override
  State<ImportContactsScreen> createState() => _ImportContactsScreenState();
}

class _ImportContactsScreenState extends State<ImportContactsScreen> {
  final ContactsService _contactsService = ContactsService();
  List<Contact> _allContacts = [];
  List<Contact> _filteredContacts = [];
  final Set<Contact> _selectedContacts = {};
  bool _isLoading = false;
  bool _isLoadingMore = false;
  int _loadedCount = 0;
  final TextEditingController _searchController = TextEditingController();
  
  // Pagination - increased page size for faster scrolling
  static const int _pageSize = 500;
  List<Contact> _displayedContacts = [];
  final ScrollController _scrollController = ScrollController();
  bool _returnResult = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['returnResult'] == true) {
      _returnResult = true;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 500) {
      if (!_isLoadingMore && _displayedContacts.length < _filteredContacts.length) {
        _loadMoreContacts();
      }
    }
  }

  void _loadMoreContacts() {
    setState(() => _isLoadingMore = true);
    
    Future.delayed(const Duration(milliseconds: 100), () {
      final startIndex = _displayedContacts.length;
      final endIndex = (_displayedContacts.length + _pageSize).clamp(0, _filteredContacts.length);
      
      setState(() {
        _displayedContacts.addAll(_filteredContacts.sublist(startIndex, endIndex));
        _isLoadingMore = false;
      });
    });
  }

  Future<void> _loadContacts() async {
    setState(() {
      _isLoading = true;
      _loadedCount = 0;
      _displayedContacts.clear();
    });

    try {
      final hasPermission = await _contactsService.requestPermission();
      
      if (hasPermission) {
        // Show loading dialog with progress
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => PopScope(
              canPop: false,
              child: AlertDialog(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    const Text('Loading contacts...'),
                    const SizedBox(height: 8),
                    Text(
                      'This may take a moment for large contact lists',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        
        // Load contacts in background
        final contacts = await _contactsService.getAllContacts();
        
        // Hide loading dialog
        if (mounted) {
          Navigator.of(context).pop();
        }
        
        setState(() {
          _allContacts = contacts;
          _filteredContacts = contacts;
          _loadedCount = contacts.length;
          
          // Load first page only
          final endIndex = _pageSize.clamp(0, contacts.length);
          _displayedContacts = contacts.sublist(0, endIndex);
        });
        
        // Show summary for large lists
        if (mounted && contacts.length > 5000) {
          NotificationHelper.showSuccessSnackBar(
            context,
            'Loaded ${contacts.length} contacts. Showing first 100. Scroll for more.',
          );
        }
      } else {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(
            context,
            'Contacts permission denied',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(
          context,
          'Error loading contacts: $e',
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterContacts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredContacts = _allContacts;
      } else {
        _filteredContacts = _allContacts.where((contact) {
          return contact.displayName.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
      
      // Reset pagination
      _displayedContacts.clear();
      final endIndex = _pageSize.clamp(0, _filteredContacts.length);
      _displayedContacts = _filteredContacts.sublist(0, endIndex);
    });
  }

  void _toggleContact(Contact contact) {
    setState(() {
      if (_selectedContacts.contains(contact)) {
        _selectedContacts.remove(contact);
      } else {
        _selectedContacts.add(contact);
      }
    });
  }

  void _selectAll() {
    setState(() {
      // Select all displayed AND all filtered contacts
      _selectedContacts.addAll(_filteredContacts);
    });
    NotificationHelper.showSuccessSnackBar(
      context,
      'Selected ${_filteredContacts.length} contacts',
    );
  }

  void _deselectAll() {
    setState(() {
      _selectedContacts.clear();
    });
  }

  Future<void> _proceedToSend() async {
    if (_selectedContacts.isEmpty) {
      NotificationHelper.showWarningSnackBar(
        context,
        'Please select at least one contact',
      );
      return;
    }

    final phoneNumbers = await _contactsService.getPhoneNumbersFromContacts(
      _selectedContacts.toList(),
    );

    if (phoneNumbers.isEmpty) {
      if (mounted) {
        NotificationHelper.showWarningSnackBar(
          context,
          'Selected contacts have no phone numbers',
        );
      }
      return;
    }

    if (!mounted) return;
    if (_returnResult) {
      Navigator.pop(context, phoneNumbers);
    } else {
      Navigator.pushNamed(
        context,
        '/choose-method',
        arguments: phoneNumbers,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import from Contacts'),
        backgroundColor: Colors.orange,
        actions: [
          if (_selectedContacts.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_all),
              onPressed: _deselectAll,
              tooltip: 'Deselect All',
            ),
          if (_filteredContacts.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.select_all),
              onPressed: _selectAll,
              tooltip: 'Select All',
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: _filterContacts,
            ),
          ),
          if (_selectedContacts.isNotEmpty)
            Container(
              color: Colors.orange[50],
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.orange),
                  const SizedBox(width: 8),
                  Text(
                    '${_selectedContacts.length} contacts selected',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Loading contacts...',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                          ),
                        ),
                        if (_loadedCount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Found $_loadedCount contacts',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : _filteredContacts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.contacts_outlined,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No contacts found',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          // Show stats banner
                          Container(
                            color: Colors.blue[50],
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(
                              children: [
                                Icon(Icons.info_outline, size: 16, color: Colors.blue[700]),
                                const SizedBox(width: 8),
                                Text(
                                  'Showing ${_displayedContacts.length} of ${_filteredContacts.length} contacts',
                                  style: TextStyle(fontSize: 12, color: Colors.blue[900]),
                                ),
                                if (_displayedContacts.length < _filteredContacts.length)
                                  Expanded(
                                    child: Text(
                                      ' • Scroll for more',
                                      style: TextStyle(fontSize: 12, color: Colors.blue[700]),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              controller: _scrollController,
                              itemCount: _displayedContacts.length + (_isLoadingMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                // Show loading indicator at bottom
                                if (index == _displayedContacts.length) {
                                  return const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                
                                final contact = _displayedContacts[index];
                                final isSelected = _selectedContacts.contains(contact);
                                final phoneCount = contact.phones.length;

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isSelected ? Colors.orange : Colors.grey,
                              child: Text(
                                contact.displayName.isNotEmpty
                                    ? contact.displayName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text(contact.displayName),
                            subtitle: Text(
                              phoneCount > 0
                                  ? contact.phones.first.number
                                  : 'No phone number',
                            ),
                            trailing: Checkbox(
                              value: isSelected,
                              onChanged: (value) => _toggleContact(contact),
                              activeColor: Colors.orange,
                            ),
                            onTap: () => _toggleContact(contact),
                          );
                        },
                      ),
                    ),
                  ],
                ),
          ),
        ],
      ),
      bottomNavigationBar: _selectedContacts.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: _proceedToSend,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text(
                  'Proceed to Send SMS',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            )
          : null,
    );
  }
}
