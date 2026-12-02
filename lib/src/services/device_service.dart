import 'dart:io'; //should not be used for web

import 'dart:math';

import 'package:agradiance_mobile_kits/src/utils/platform_constant.dart';
import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DeviceService {
  DeviceService._internal({required this._deviceInfoPlugin});
  static final DeviceService _instance = DeviceService._internal(
    deviceInfoPlugin: DeviceInfoPlugin(),
  );
  //
  static final DeviceService instance = DeviceService();

  factory DeviceService() {
    return _instance;
  }

  final DeviceInfoPlugin _deviceInfoPlugin;

  String? _deviceId;
  String? _deviceModel;

  Future<AndroidDeviceInfo> get androidInfo => _deviceInfoPlugin.androidInfo;

  static const _webIdKey = 'agradiance.device.webId';

  /// An id for this device, the same every time the app runs here.
  ///
  /// Android: the Android ID (Settings.Secure.ANDROID_ID). It stays the same
  /// across reinstalls for apps signed with the same key and changes after a
  /// factory reset. (AndroidDeviceInfo.id is Build.ID, the OS build number,
  /// which is the same on every phone running that build, so it can't
  /// identify a device.)
  /// Web: a random id kept in the browser's storage (the user agent is
  /// shared by everyone on the same browser version).
  Future<String?> get deviceId async {
    if (_deviceId != null) {
      return _deviceId;
    }
    if (kIsWeb || kIsWasm) {
      _deviceId = await _webDeviceId();
    } else if (Platform.isAndroid) {
      String? androidId;
      try {
        androidId = await const AndroidId().getId();
      } catch (_) {
        androidId = null;
      }
      // Fallback only if the plugin isn't available: not unique per device.
      _deviceId = (androidId != null && androidId.isNotEmpty)
          ? androidId
          : 'build:${(await _deviceInfoPlugin.androidInfo).id}';
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await _deviceInfoPlugin.iosInfo;
      _deviceId = iosInfo.identifierForVendor;
    } else if (Platform.isWindows) {
      WindowsDeviceInfo windowsInfo = await _deviceInfoPlugin.windowsInfo;
      _deviceId = windowsInfo.deviceId;
    } else if (Platform.isLinux) {
      LinuxDeviceInfo linuxInfo = await _deviceInfoPlugin.linuxInfo;
      _deviceId = linuxInfo.machineId;
    } else if (Platform.isMacOS) {
      MacOsDeviceInfo macInfo = await _deviceInfoPlugin.macOsInfo;
      _deviceId = macInfo.systemGUID;
    } else {
      _deviceId = null;
    }

    return _deviceId;
  }

  Future<String> _webDeviceId() async {
    const storage = FlutterSecureStorage();
    try {
      final saved = await storage.read(key: _webIdKey);
      if (saved != null && saved.isNotEmpty) return saved;
    } catch (_) {}
    final random = Random.secure();
    final id = List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    try {
      await storage.write(key: _webIdKey, value: id);
    } catch (_) {}
    return id;
  }

  Future<String?> get deviceModel async {
    if (_deviceModel != null) {
      return _deviceModel;
    }

    if (kIsWeb || kIsWasm) {
      _deviceModel = (await _deviceInfoPlugin.webBrowserInfo).browserName.name;
    } else if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await _deviceInfoPlugin.androidInfo;
      // e.g. "SM-A145F" (Build.MODEL) rather than the codename.
      _deviceModel = androidInfo.model;
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await _deviceInfoPlugin.iosInfo;
      // _deviceModel = iosInfo.modelName;
      _deviceModel = iosInfo.systemName;
    } else if (Platform.isWindows) {
      WindowsDeviceInfo windowsInfo = await _deviceInfoPlugin.windowsInfo;
      _deviceModel = windowsInfo.computerName;
    } else if (Platform.isLinux) {
      LinuxDeviceInfo linuxInfo = await _deviceInfoPlugin.linuxInfo;
      _deviceModel = linuxInfo.variant;
    } else if (Platform.isMacOS) {
      MacOsDeviceInfo macInfo = await _deviceInfoPlugin.macOsInfo;
      // _deviceModel = macInfo.modelName;
      _deviceModel = macInfo.computerName;
    } else {
      _deviceModel = null;
    }

    return _deviceModel;
  }

  String get platform {
    return PlatformUtils.platformName;
  }
}
