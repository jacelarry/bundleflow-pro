import 'package:flutter/material.dart';
import '../models/sms_menu.dart';
import '../services/interactive_sms_service.dart';
import '../utils/notification_helper.dart';

class InteractiveSmsMenuScreen extends StatefulWidget {
  const InteractiveSmsMenuScreen({super.key});

  @override
  State<InteractiveSmsMenuScreen> createState() => _InteractiveSmsMenuScreenState();
}

class _InteractiveSmsMenuScreenState extends State<InteractiveSmsMenuScreen> {
  final InteractiveSmsService _service = InteractiveSmsService();
  List<SmsMenu> _menus = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadMenus();
  }

  Future<void> _loadMenus() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _menus = await _service.getAllMenus();
      if (!mounted) return;
      setState(() {});
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _cleanAllMenuData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clean Menu Data'),
        content: const Text(
          'This will remove all + signs and fix formatting in all menus. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clean Data'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      // Get all menus
      final menus = await _service.getAllMenus();
      
      // Clean each menu
      for (final menu in menus) {
        final cleanedMenu = SmsMenu(
          id: menu.id,
          name: menu.name,
          headerMessage: menu.headerMessage.replaceAll('+', ' '),
          options: menu.options.map((o) => SmsMenuOption(
            id: o.id,
            optionNumber: o.optionNumber,
            description: o.description.replaceAll('+', ' '),
            details: o.details.replaceAll('+', ' '),
            price: o.price,
          )).toList(),
          footerMessage: menu.footerMessage.replaceAll('+', ' '),
          tillNumber: menu.tillNumber,
          createdAt: menu.createdAt,
        );
        await _service.saveMenu(cleanedMenu);
      }
      
      await _loadMenus();
      
      if (mounted) {
        NotificationHelper.showSuccessSnackBar(
          context,
          'All menus cleaned successfully',
        );
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(
          context,
          'Error cleaning menus: $e',
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _createNewMenu() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateMenuScreen(),
      ),
    ).then((_) {
      if (mounted) _loadMenus();
    });
  }

  void _editMenu(SmsMenu menu) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateMenuScreen(menu: menu),
      ),
    ).then((_) {
      if (mounted) _loadMenus();
    });
  }

  Future<void> _deleteMenu(SmsMenu menu) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Menu'),
        content: Text('Delete menu "${menu.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _service.deleteMenu(menu.id);
      _loadMenus();
      if (mounted) {
        NotificationHelper.showSuccessSnackBar(context, 'Menu deleted');
      }
    }
  }

  void _useMenu(SmsMenu menu) async {
    // Show options to import from contacts or excel
    final source = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Recipients',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.contacts, color: Colors.orange, size: 32),
              title: const Text('Import from Contacts'),
              subtitle: const Text('Select from phone contacts'),
              onTap: () => Navigator.pop(context, 'contacts'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.file_upload, color: Colors.green, size: 32),
              title: const Text('Import from Excel'),
              subtitle: const Text('Select Excel file with numbers'),
              onTap: () => Navigator.pop(context, 'excel'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;

    // Import based on selection
    final phoneNumbers = await Navigator.pushNamed(
      context,
      source == 'contacts' ? '/import-contacts' : '/import-excel',
      arguments: {'returnResult': true},
    );
    
    if (phoneNumbers == null || phoneNumbers is! List || phoneNumbers.isEmpty) {
      if (mounted) {
        NotificationHelper.showWarningSnackBar(
          context,
          'No contacts selected',
        );
      }
      return;
    }
    
    if (!mounted) return;
    
    // Navigate to choose method, pass menu message through
    await Navigator.pushNamed(
      context,
      '/choose-method',
      arguments: {
        'phoneNumbers': phoneNumbers.cast<String>(),
        'message': menu.buildFullMessage(),
        'menuId': menu.id,
        'isInteractive': true,
      },
    );
  }

  void _sendMenuDirectly(SmsMenu menu) {
    // Go straight to send screen with menu message
    Navigator.pushNamed(
      context,
      '/send-sms',
      arguments: {
        'phoneNumbers': <String>[], // Empty - will prompt to select
        'method': 'phone', // Default to phone
        'message': menu.buildFullMessage(),
        'menuId': menu.id,
        'isInteractive': true,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Interactive SMS Menus'),
        elevation: 0,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'clean') {
                _cleanAllMenuData();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'clean',
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services, size: 20),
                    SizedBox(width: 8),
                    Text('Clean Menu Data'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _menus.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _menus.length,
                  itemBuilder: (context, index) {
                    final menu = _menus[index];
                    return _buildMenuCard(menu);
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createNewMenu,
        icon: const Icon(Icons.add),
        label: const Text('Create Menu'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.menu_book,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No Interactive Menus',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first interactive SMS menu',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _createNewMenu,
            icon: const Icon(Icons.add),
            label: const Text('Create Menu'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(SmsMenu menu) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              child: Icon(Icons.menu_book, color: Colors.blue.shade700),
            ),
            title: Text(
              menu.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${menu.options.length} options • Till: ${menu.tillNumber}',
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20),
                      SizedBox(width: 8),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'edit') {
                  _editMenu(menu);
                } else if (value == 'delete') {
                  _deleteMenu(menu);
                }
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preview:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    menu.buildFullMessage(),
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _useMenu(menu),
                    icon: const Icon(Icons.contacts),
                    label: const Text('Select & Send'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _sendMenuDirectly(menu),
                    icon: const Icon(Icons.send),
                    label: const Text('Send Now'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CreateMenuScreen extends StatefulWidget {
  final SmsMenu? menu;

  const CreateMenuScreen({super.key, this.menu});

  @override
  State<CreateMenuScreen> createState() => _CreateMenuScreenState();
}

class _CreateMenuScreenState extends State<CreateMenuScreen> {
  final InteractiveSmsService _service = InteractiveSmsService();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _headerController = TextEditingController();
  final TextEditingController _footerController = TextEditingController();
  final TextEditingController _tillController = TextEditingController();
  
  final List<Map<String, TextEditingController>> _optionControllers = [];

  @override
  void initState() {
    super.initState();
    if (widget.menu != null) {
      _loadExistingMenu();
    } else {
      _addOption(); // Start with one option
    }
  }

  void _loadExistingMenu() {
    final menu = widget.menu!;
    _nameController.text = menu.name;
    _headerController.text = menu.headerMessage;
    _footerController.text = menu.footerMessage;
    _tillController.text = menu.tillNumber;

    for (final option in menu.options) {
      _optionControllers.add({
        'number': TextEditingController(text: option.optionNumber),
        'description': TextEditingController(text: option.description),
        'details': TextEditingController(text: option.details),
        'price': TextEditingController(text: option.price.toString()),
      });
    }
  }

  void _addOption() {
    setState(() {
      _optionControllers.add({
        'number': TextEditingController(text: '${_optionControllers.length + 1}'),
        'description': TextEditingController(),
        'details': TextEditingController(),
        'price': TextEditingController(),
      });
    });
  }

  void _removeOption(int index) {
    setState(() {
      for (final controller in _optionControllers[index].values) {
        controller.dispose();
      }
      _optionControllers.removeAt(index);
    });
  }

  Future<void> _saveMenu() async {
    if (_nameController.text.isEmpty) {
      NotificationHelper.showWarningSnackBar(context, 'Please enter menu name');
      return;
    }

    if (_tillController.text.isEmpty) {
      NotificationHelper.showWarningSnackBar(context, 'Please enter Till Number');
      return;
    }

    if (_optionControllers.isEmpty) {
      NotificationHelper.showWarningSnackBar(context, 'Add at least one option');
      return;
    }

    final options = <SmsMenuOption>[];
    for (final controllers in _optionControllers) {
      if (controllers['description']!.text.isEmpty) {
        NotificationHelper.showWarningSnackBar(context, 'Fill all option details');
        return;
      }

      // Clean the text by replacing + with spaces - don't use Uri.decodeComponent as text is not actually encoded
      options.add(SmsMenuOption(
        id: DateTime.now().millisecondsSinceEpoch.toString() + options.length.toString(),
        optionNumber: controllers['number']!.text,
        description: controllers['description']!.text.replaceAll('+', ' '),
        details: controllers['details']!.text.replaceAll('+', ' '),
        price: double.tryParse(controllers['price']!.text) ?? 0,
      ));
    }

    final menu = SmsMenu(
      id: widget.menu?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text,
      headerMessage: (_headerController.text.isEmpty 
          ? 'Choose an option:' 
          : _headerController.text).replaceAll('+', ' '),
      options: options,
      footerMessage: (_footerController.text.isEmpty 
          ? 'Thank you!' 
          : _footerController.text).replaceAll('+', ' '),
      tillNumber: _tillController.text,
    );

    await _service.saveMenu(menu);

    if (mounted) {
      NotificationHelper.showSuccessSnackBar(
        context,
        widget.menu == null ? 'Menu created' : 'Menu updated',
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.menu == null ? 'Create Menu' : 'Edit Menu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveMenu,
            tooltip: 'Save Menu',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Menu Name',
                hintText: 'e.g., Data Bundles Menu',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _tillController,
              decoration: const InputDecoration(
                labelText: 'M-Pesa Till Number',
                hintText: 'e.g., 123456',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.payment),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _headerController,
              decoration: const InputDecoration(
                labelText: 'Header Message (Optional)',
                hintText: 'Welcome! Choose your bundle:',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.message),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _footerController,
              decoration: const InputDecoration(
                labelText: 'Footer Message (Optional)',
                hintText: 'Thank you for choosing us!',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.message),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Menu Options',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: _addOption,
                  icon: const Icon(Icons.add_circle),
                  tooltip: 'Add Option',
                  color: Colors.blue,
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            ...List.generate(_optionControllers.length, (index) {
              return _buildOptionCard(index);
            }),
            
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveMenu,
                icon: const Icon(Icons.save),
                label: Text(widget.menu == null ? 'Create Menu' : 'Update Menu'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionCard(int index) {
    final controllers = _optionControllers[index];
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Option ${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (_optionControllers.length > 1)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _removeOption(index),
                    tooltip: 'Remove Option',
                  ),
              ],
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: controllers['number'],
              decoration: const InputDecoration(
                labelText: 'Option Number',
                hintText: '1',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: controllers['description'],
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Daily Bundle',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: controllers['details'],
              decoration: const InputDecoration(
                labelText: 'Details',
                hintText: '250MB valid for 24hrs',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            
            TextField(
              controller: controllers['price'],
              decoration: const InputDecoration(
                labelText: 'Price (KES)',
                hintText: '20',
                border: OutlineInputBorder(),
                isDense: true,
                prefixText: 'KES ',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _headerController.dispose();
    _footerController.dispose();
    _tillController.dispose();
    for (final controllers in _optionControllers) {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }
}
