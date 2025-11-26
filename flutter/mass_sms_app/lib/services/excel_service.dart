import 'dart:io';
import 'dart:convert';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ExcelService {
  static final ExcelService _instance = ExcelService._internal();
  factory ExcelService() => _instance;
  ExcelService._internal();

  static const String _foldersKey = 'contact_folders';

  // Contact folder model
  Map<String, List<String>> _contactFolders = {};

  Future<void> loadFolders() async {
    final prefs = await SharedPreferences.getInstance();
    final foldersJson = prefs.getString(_foldersKey);
    if (foldersJson != null) {
      final Map<String, dynamic> decoded = jsonDecode(foldersJson);
      _contactFolders = decoded.map((key, value) => 
        MapEntry(key, List<String>.from(value))
      );
    }
  }

  Future<void> saveFolders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_foldersKey, jsonEncode(_contactFolders));
  }

  Future<List<String>> getFolderNames() async {
    await loadFolders();
    return _contactFolders.keys.toList();
  }

  Future<List<String>> getContactsInFolder(String folderName) async {
    await loadFolders();
    return _contactFolders[folderName] ?? [];
  }

  Future<void> createFolder(String folderName, List<String> phoneNumbers) async {
    await loadFolders();
    _contactFolders[folderName] = phoneNumbers;
    await saveFolders();
  }

  Future<void> deleteFolder(String folderName) async {
    await loadFolders();
    _contactFolders.remove(folderName);
    await saveFolders();
  }

  Future<void> updateFolder(String folderName, List<String> phoneNumbers) async {
    await loadFolders();
    if (_contactFolders.containsKey(folderName)) {
      _contactFolders[folderName] = phoneNumbers;
      await saveFolders();
    }
  }

  Future<Map<String, List<String>>> getAllFolders() async {
    await loadFolders();
    return Map.from(_contactFolders);
  }

  Future<String?> pickExcelFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result != null && result.files.single.path != null) {
        return result.files.single.path;
      }
      return null;
    } catch (e) {
      throw Exception('Error picking file: $e');
    }
  }

  Future<List<String>> extractPhoneNumbers(String filePath) async {
    try {
      final bytes = File(filePath).readAsBytesSync();
      final excel = Excel.decodeBytes(bytes);
      final List<String> phoneNumbers = [];

      for (var table in excel.tables.keys) {
        final sheet = excel.tables[table];
        if (sheet == null) continue;

        // Assuming phone numbers are in the first column
        for (var row in sheet.rows.skip(1)) { // Skip header
          if (row.isNotEmpty && row[0] != null) {
            final cellValue = row[0]!.value;
            String? phoneNumber;

            if (cellValue is TextCellValue) {
              phoneNumber = cellValue.value.toString();
            } else if (cellValue is IntCellValue) {
              phoneNumber = cellValue.value.toString();
            } else if (cellValue is DoubleCellValue) {
              phoneNumber = cellValue.value.toStringAsFixed(0);
            }

            if (phoneNumber.trim().isNotEmpty) {
              // Clean the phone number (remove spaces, dashes, etc.)
              final cleaned = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
              if (cleaned.isNotEmpty) {
                phoneNumbers.add(cleaned);
              }
            }
          }
        }
      }

      return phoneNumbers;
    } catch (e) {
      throw Exception('Error reading Excel file: $e');
    }
  }

  Future<Map<String, dynamic>> validateExcelFile(String filePath) async {
    try {
      final bytes = File(filePath).readAsBytesSync();
      final excel = Excel.decodeBytes(bytes);
      
      int totalRows = 0;
      int validNumbers = 0;
      final List<String> errors = [];

      for (var table in excel.tables.keys) {
        final sheet = excel.tables[table];
        if (sheet == null) continue;

        for (var row in sheet.rows.skip(1)) {
          totalRows++;
          if (row.isNotEmpty && row[0] != null) {
            final cellValue = row[0]!.value;
            String? phoneNumber;

            if (cellValue is TextCellValue) {
              phoneNumber = cellValue.value.toString();
            } else if (cellValue is IntCellValue) {
              phoneNumber = cellValue.value.toString();
            } else if (cellValue is DoubleCellValue) {
              phoneNumber = cellValue.value.toStringAsFixed(0);
            }

            if (phoneNumber.trim().isNotEmpty) {
              final cleaned = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
              if (cleaned.length >= 10) {
                validNumbers++;
              } else {
                errors.add('Row ${totalRows + 1}: Invalid phone number');
              }
            }
          }
        }
      }

      return {
        'totalRows': totalRows,
        'validNumbers': validNumbers,
        'errors': errors,
        'isValid': validNumbers > 0,
      };
    } catch (e) {
      return {
        'totalRows': 0,
        'validNumbers': 0,
        'errors': ['Error validating file: $e'],
        'isValid': false,
      };
    }
  }
}
