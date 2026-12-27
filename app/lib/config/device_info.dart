import 'dart:io';

import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/model/usuario/usuario_dispositivo_model.dart';

/// Identificação do aparelho: id (Android ID / `identifierForVendor` no iOS), nome, sistema operacional e
/// plataforma (`device_info_plus`), mais o app instalado (`package_info_plus`: versão, build, loja e as datas de
/// instalação e da última atualização). O fuso ([fuso]) é lido a cada chamada.
///
/// Só existe em Android e iOS; nas outras plataformas (web, desktop) [initialize] lança [UnsupportedError].
class DeviceInfo {
  DeviceInfo._();

  static final DeviceInfo instance = DeviceInfo._();

  final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();
  final AndroidId _androidId = const AndroidId();

  Future<void>? _initialization;
  String? _deviceId;
  String? _name;
  String? _operatingSystem;
  String? _platform;
  PackageInfo? _app;

  String get deviceId => _deviceId ?? _notInitialized('deviceId');
  String get name => _name ?? _notInitialized('name');
  String get operatingSystem => _operatingSystem ?? _notInitialized('operatingSystem');

  /// `android` ou `ios`.
  String get platform => _platform ?? _notInitialized('platform');

  /// Versão do app (`versionName` / `CFBundleShortVersionString`).
  String get appVersion => (_app ?? _notInitialized('appVersion')).version;

  /// Build do app (`versionCode` / `CFBundleVersion`).
  String get appBuild => (_app ?? _notInitialized('appBuild')).buildNumber;

  /// Loja de onde o app foi instalado; nula se instalado à mão (ou se a plataforma não informar).
  String? get appStore => (_app ?? _notInitialized('appStore')).installerStore;

  DateTime? get appInstalledAt => (_app ?? _notInitialized('appInstalledAt')).installTime;
  DateTime? get appUpdatedAt => (_app ?? _notInitialized('appUpdatedAt')).updateTime;

  /// Fuso IANA atual do aparelho (ex.: `America/Sao_Paulo`), lido a cada chamada (a pessoa pode ter viajado); nulo
  /// se a plataforma não informar.
  static Future<String?> fuso() async {
    try {
      final fuso = (await FlutterTimezone.getLocalTimezone()).identifier;
      return fuso.isEmpty ? null : fuso;
    } catch (_) {
      return null;
    }
  }

  /// Lê os dados uma vez; se falhar, a próxima chamada tenta de novo.
  Future<void> initialize() {
    return _initialization ??= _loadDeviceInfo();
  }

  Future<void> _loadDeviceInfo() async {
    try {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
        throw UnsupportedError('Device information is supported only on Android and iOS.');
      }

      _app = await PackageInfo.fromPlatform();
      if (Platform.isAndroid) {
        final info = await _deviceInfoPlugin.androidInfo;
        final id = await _androidId.getId();
        if (id == null || id.isEmpty) {
          throw StateError('Could not retrieve the Android device ID.');
        }

        _deviceId = id;
        _name = info.name.isNotEmpty ? info.name : '${info.manufacturer} ${info.model}';
        _operatingSystem = 'Android ${info.version.release}';
        _platform = UsuarioDispositivoModel.kAndroid;
      } else {
        final info = await _deviceInfoPlugin.iosInfo;
        final id = info.identifierForVendor;
        if (id == null || id.isEmpty) {
          throw StateError('Could not retrieve the iOS device ID.');
        }

        _deviceId = id;
        _name = info.name;
        _operatingSystem = '${info.systemName} ${info.systemVersion}';
        _platform = UsuarioDispositivoModel.kIos;
      }
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Never _notInitialized(String property) {
    throw StateError('DeviceInfo.initialize() must complete before reading $property.');
  }
}
