import 'package:commons/commons.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BBSecureStorage {
  final _secureStorage = const FlutterSecureStorage();

  Future<void> writeSecureData(SecureStorageModel newItem) async {
    try {
      await _secureStorage.write(key: newItem.key, value: newItem.value, aOptions: _getAndroidOptions());
    } catch (ex) {
      // BBLog.print(ex.toString(), name: 'AAI Cmn', title: kErro);
    }
  }

  Future<String?> readSecureData(String key) async {
    try {
      var readData = await _secureStorage.read(key: key, aOptions: _getAndroidOptions());
      return readData;
    } catch (ex) {
      // BBLog.print(ex.toString(), name: 'AAI Cmn', title: kErro);
      return kVazio;
    }
  }

  Future<void> deleteSecureDataByKey(String key) async {
    try {
      await _secureStorage.delete(key: key, aOptions: _getAndroidOptions());
    } catch (ex) {
      // BBLog.print(ex.toString(), name: 'AAI Cmn', title: kErro);
    }
  }

  Future<List<String>> readAllSecureData() async {
    List<String> list = [];
    try {
      var allData = await _secureStorage.readAll(aOptions: _getAndroidOptions());
      list = allData.entries.map((e) => e.key).toList();
      return list;
    } catch (ex) {
      // BBLog.print(ex.toString(), name: 'AAI Cmn', title: kErro);
      return list;
    }
  }

  // AndroidOptions _getAndroidOptions() => const AndroidOptions(encryptedSharedPreferences: true);
  AndroidOptions _getAndroidOptions() => const AndroidOptions();
}
