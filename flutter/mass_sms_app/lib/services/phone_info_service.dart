import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class PhoneInfoService {
  static final PhoneInfoService _instance = PhoneInfoService._internal();
  factory PhoneInfoService() => _instance;
  PhoneInfoService._internal();

  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  // SMS batch sizes by phone brand (messages per batch before delay)
  final Map<String, int> smsBatchSizeByBrand = {
    "OPPO": 200,
    "SAMSUNG": 300,
    "XIAOMI": 250,
    "TECNO": 150,
    "HUAWEI": 150,
    "REALME": 200,
    "INFINIX": 150,
    "VIVO": 200,
    "ITEL": 100,
    "NOKIA": 200,
  };

  // Delay in seconds between batches
  final Map<String, int> delayBetweenBatchesByBrand = {
    "OPPO": 10,
    "SAMSUNG": 10,
    "XIAOMI": 10,
    "TECNO": 15,
    "HUAWEI": 10,
    "REALME": 10,
    "INFINIX": 15,
    "VIVO": 10,
    "ITEL": 20,
    "NOKIA": 10,
  };

  Future<Map<String, String>> getPhoneInfo() async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      return {
        'device': androidInfo.model,
        'manufacturer': androidInfo.manufacturer,
        'androidVersion': androidInfo.version.release,
        'sdkInt': androidInfo.version.sdkInt.toString(),
        'brand': androidInfo.brand,
      };
    } catch (e) {
      return {
        'error': 'Could not get device info: $e',
      };
    }
  }

  Future<bool> checkSmsPermission() async {
    final status = await Permission.sms.status;
    return status.isGranted;
  }

  Future<bool> requestSmsPermission() async {
    final status = await Permission.sms.request();
    return status.isGranted;
  }

  Future<bool> checkContactsPermission() async {
    final status = await Permission.contacts.status;
    return status.isGranted;
  }

  Future<bool> requestContactsPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  Future<bool> checkStoragePermission() async {
    final status = await Permission.storage.status;
    return status.isGranted;
  }

  Future<bool> requestStoragePermission() async {
    final status = await Permission.storage.request();
    return status.isGranted;
  }

  Future<bool> requestAllPermissions() async {
    final Map<Permission, PermissionStatus> statuses = await [
      Permission.sms,
      Permission.contacts,
      Permission.storage,
    ].request();

    return statuses.values.every((status) => status.isGranted);
  }

  int getSmsBatchSize(String brand) {
    return smsBatchSizeByBrand[brand] ?? 100;
  }

  int getBatchDelay(String brand) {
    return delayBetweenBatchesByBrand[brand] ?? 10;
  }

  Future<String> getPhoneBrand() async {
    final info = DeviceInfoPlugin();
    final android = await info.androidInfo;
    return android.brand.toUpperCase();
  }

  Future<int> getEstimatedBatches(int totalMessages) async {
    final brand = await getPhoneBrand();
    final batchSize = getSmsBatchSize(brand);
    return (totalMessages / batchSize).ceil();
  }

  Future<Map<String, dynamic>> getSmsBatchInfo() async {
    try {
      final androidInfo = await _deviceInfo.androidInfo;
      final brand = androidInfo.brand.toUpperCase();
      final batchSize = getSmsBatchSize(brand);
      final batchDelay = getBatchDelay(brand);
      
      return {
        'brand': androidInfo.brand,
        'model': androidInfo.model,
        'batchSize': batchSize,
        'batchDelay': batchDelay,
        'hasCustomConfig': smsBatchSizeByBrand.containsKey(brand),
      };
    } catch (e) {
      return {
        'brand': 'Unknown',
        'model': 'Unknown',
        'batchSize': 100,
        'batchDelay': 10,
        'hasCustomConfig': false,
      };
    }
  }
}
