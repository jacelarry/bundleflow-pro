import 'package:flutter/material.dart';
import '../services/excel_service.dart';
import '../utils/notification_helper.dart';

class ImportExcelScreen extends StatefulWidget {
  const ImportExcelScreen({super.key});

  @override
  State<ImportExcelScreen> createState() => _ImportExcelScreenState();
}

class _ImportExcelScreenState extends State<ImportExcelScreen> {
  final ExcelService _excelService = ExcelService();
  final TextEditingController _folderNameController = TextEditingController();
  List<String> _phoneNumbers = [];
  List<String> _folderNames = [];
  bool _isLoading = false;
  String? _fileName;
  bool _returnResult = false;

  @override
  void initState() {
    super.initState();
    _loadFolders();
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
    _folderNameController.dispose();
    super.dispose();
  }

  Future<void> _loadFolders() async {
    final folders = await _excelService.getFolderNames();
    setState(() {
      _folderNames = folders;
    });
  }

  Future<void> _pickAndLoadExcel() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final filePath = await _excelService.pickExcelFile();
      
      if (filePath != null) {
        _fileName = filePath.split('\\').last;
        
        // Validate the file first
        final validation = await _excelService.validateExcelFile(filePath);
        
        if (validation['isValid']) {
          final numbers = await _excelService.extractPhoneNumbers(filePath);
          setState(() {
            _phoneNumbers = numbers;
          });
          
          if (mounted) {
            NotificationHelper.showSuccessSnackBar(
              context,
              'Loaded ${numbers.length} phone numbers',
            );
            _showSaveFolderDialog();
          }
        } else {
          if (mounted) {
            NotificationHelper.showErrorSnackBar(
              context,
              'Invalid Excel file: ${validation['errors'].first}',
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(
          context,
          'Error loading Excel file: $e',
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _showSaveFolderDialog() async {
    _folderNameController.clear();
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Save to Folder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _folderNameController,
              decoration: const InputDecoration(
                labelText: 'Folder Name',
                hintText: 'e.g., Staff, Customers, VIP',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Skip'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true && _folderNameController.text.isNotEmpty) {
      try {
        await _excelService.createFolder(
          _folderNameController.text.trim(),
          _phoneNumbers,
        );
        await _loadFolders();
        if (mounted) {
          NotificationHelper.showSuccessSnackBar(
            context,
            'Saved to folder: ${_folderNameController.text}',
          );
        }
      } catch (e) {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(
            context,
            'Error saving folder: $e',
          );
        }
      }
    }
  }

  Future<void> _loadFromFolder(String folderName) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final numbers = await _excelService.getContactsInFolder(folderName);
      setState(() {
        _phoneNumbers = numbers;
        _fileName = folderName;
      });
      
      if (mounted) {
        NotificationHelper.showSuccessSnackBar(
          context,
          'Loaded ${numbers.length} contacts from $folderName',
        );
      }
    } catch (e) {
      if (mounted) {
        NotificationHelper.showErrorSnackBar(
          context,
          'Error loading folder: $e',
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteFolder(String folderName) async {
    final confirmed = await NotificationHelper.showConfirmDialog(
      context,
      'Delete Folder',
      'Are you sure you want to delete the folder "$folderName"?',
    );

    if (confirmed) {
      try {
        await _excelService.deleteFolder(folderName);
        await _loadFolders();
        if (_fileName == folderName) {
          setState(() {
            _phoneNumbers = [];
            _fileName = null;
          });
        }
        if (mounted) {
          NotificationHelper.showSuccessSnackBar(
            context,
            'Folder deleted: $folderName',
          );
        }
      } catch (e) {
        if (mounted) {
          NotificationHelper.showErrorSnackBar(
            context,
            'Error deleting folder: $e',
          );
        }
      }
    }
  }

  void _proceedToSend() {
    if (_phoneNumbers.isEmpty) {
      NotificationHelper.showWarningSnackBar(
        context,
        'Please load an Excel file first',
      );
      return;
    }
    if (_returnResult) {
      Navigator.pop(context, _phoneNumbers);
    } else {
      Navigator.pushNamed(
        context,
        '/choose-method',
        arguments: _phoneNumbers,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import from Excel'),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Icon(
                      Icons.file_upload,
                      size: 64,
                      color: Colors.green,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Import Phone Numbers',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Select an Excel file with phone numbers in the first column',
                      style: TextStyle(color: Colors.grey[600]),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _pickAndLoadExcel,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.folder_open),
                      label: Text(_isLoading ? 'Loading...' : 'Select Excel File'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_folderNames.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Saved Folders',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _loadFolders,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _folderNames.length,
                  itemBuilder: (context, index) {
                    final folderName = _folderNames[index];
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(right: 12),
                      child: InkWell(
                        onTap: () => _loadFromFolder(folderName),
                        child: Container(
                          width: 140,
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.folder, size: 40, color: Colors.green),
                              const SizedBox(height: 8),
                              Text(
                                folderName,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              IconButton(
                                icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                onPressed: () => _deleteFolder(folderName),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (_fileName != null)
              Card(
                elevation: 2,
                child: ListTile(
                  leading: const Icon(Icons.description, color: Colors.green),
                  title: Text(_fileName!),
                  subtitle: Text('${_phoneNumbers.length} phone numbers'),
                ),
              ),
            const SizedBox(height: 16),
            if (_phoneNumbers.isNotEmpty)
              Expanded(
                child: Card(
                  elevation: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'Phone Numbers',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView.builder(
                          itemCount: _phoneNumbers.length,
                          itemBuilder: (context, index) {
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green,
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                              title: Text(_phoneNumbers[index]),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: _phoneNumbers.isNotEmpty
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
