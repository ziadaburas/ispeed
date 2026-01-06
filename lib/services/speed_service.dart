import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SpeedService {
  static const MethodChannel _channel = MethodChannel('com.example.ispeed/speed');

  // SharedPreferences keys
  static const String keyServiceEnabled = 'service_enabled';
  static const String keyWifiEnabled = 'wifi_monitoring_enabled';
  static const String keyWifiInterface = 'wifi_interface';
  static const String keyMobileEnabled = 'mobile_monitoring_enabled';
  static const String keyMobileInterface = 'mobile_interface';
  static const String keyBluetoothEnabled = 'bluetooth_monitoring_enabled';
  static const String keyBluetoothInterface = 'bluetooth_interface';
  static const String keyHotspotEnabled = 'hotspot_monitoring_enabled';
  static const String keyHotspotInterface = 'hotspot_interface';

  final SharedPreferences _prefs;

  SpeedService(this._prefs);

  // Service control
  Future<void> startService() async {
    try {
      final interfaces = _getMonitoredInterfaces();
      await _channel.invokeMethod('startService', {'interfaces': interfaces});
      await _prefs.setBool(keyServiceEnabled, true);
    } on PlatformException catch (_) {}
  }

  Future<void> stopService() async {
    try {
      await _channel.invokeMethod('stopService');
      await _prefs.setBool(keyServiceEnabled, false);
    } on PlatformException catch (_) {}
  }

  Future<bool> isServiceRunning() async {
    try {
      final result = await _channel.invokeMethod('isServiceRunning');
      return result as bool? ?? false;
    } on PlatformException catch (_) {
      return false;
    }
  }

  Future<void> checkAndRestartService() async {
    final shouldRun = _prefs.getBool(keyServiceEnabled) ?? false;
    if (shouldRun) {
      final isRunning = await isServiceRunning();
      if (!isRunning) {
        await startService();
      }
    }
  }

  Future<void> updateMonitoredInterfaces() async {
    try {
      final interfaces = _getMonitoredInterfaces();
      await _channel.invokeMethod('updateInterfaces', {'interfaces': interfaces});
    } on PlatformException catch (_) {}
  }

  List<String> _getMonitoredInterfaces() {
    final List<String> interfaces = [];

    if (_prefs.getBool(keyWifiEnabled) ?? false) {
      final iface = _prefs.getString(keyWifiInterface);
      if (iface != null && iface.isNotEmpty) {
        interfaces.add(iface);
      }
    }
    if (_prefs.getBool(keyMobileEnabled) ?? false) {
      final iface = _prefs.getString(keyMobileInterface);
      if (iface != null && iface.isNotEmpty) {
        interfaces.add(iface);
      }
    }
    if (_prefs.getBool(keyBluetoothEnabled) ?? false) {
      final iface = _prefs.getString(keyBluetoothInterface);
      if (iface != null && iface.isNotEmpty) {
        interfaces.add(iface);
      }
    }
    if (_prefs.getBool(keyHotspotEnabled) ?? false) {
      final iface = _prefs.getString(keyHotspotInterface);
      if (iface != null && iface.isNotEmpty) {
        interfaces.add(iface);
      }
    }

    return interfaces;
  }

  // Network status checks
  Future<Map<String, dynamic>> getWifiStatus() async {
    try {
      final result = await _channel.invokeMethod('getWifiStatus');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (_) {
      return {'enabled': false, 'connected': false, 'ssid': '', 'interface': 'wlan0'};
    }
  }

  Future<Map<String, dynamic>> getMobileDataStatus() async {
    try {
      final result = await _channel.invokeMethod('getMobileDataStatus');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (_) {
      return {'enabled': false, 'connected': false, 'type': '', 'interface': 'rmnet_data0'};
    }
  }

  Future<Map<String, dynamic>> getBluetoothStatus() async {
    try {
      final result = await _channel.invokeMethod('getBluetoothStatus');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (_) {
      return {'enabled': false, 'connected': false, 'interface': 'bt-pan'};
    }
  }

  Future<Map<String, dynamic>> getHotspotStatus() async {
    try {
      final result = await _channel.invokeMethod('getHotspotStatus');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (_) {
      return {'enabled': false, 'clientCount': 0, 'interface': 'wlan0'};
    }
  }

  // Daily usage
  Future<Map<String, dynamic>> getDailyUsage(String interfaceType) async {
    try {
      final result = await _channel.invokeMethod('getDailyUsage', {'interfaceType': interfaceType});
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (_) {
      return {'download': 0, 'upload': 0, 'total': 0};
    }
  }

  // Settings
  Future<void> openWifiSettings() async {
    try {
      await _channel.invokeMethod('openWifiSettings');
    } on PlatformException catch (_) {}
  }

  Future<void> openMobileDataSettings() async {
    try {
      await _channel.invokeMethod('openMobileDataSettings');
    } on PlatformException catch (_) {}
  }

  Future<void> openBluetoothSettings() async {
    try {
      await _channel.invokeMethod('openBluetoothSettings');
    } on PlatformException catch (_) {}
  }

  Future<void> openHotspotSettings() async {
    try {
      await _channel.invokeMethod('openHotspotSettings');
    } on PlatformException catch (_) {}
  }

  // Monitoring toggles
  Future<void> setWifiMonitoring(bool enabled, String? interfaceName) async {
    await _prefs.setBool(keyWifiEnabled, enabled);
    if (interfaceName != null) {
      await _prefs.setString(keyWifiInterface, interfaceName);
    }
    await updateMonitoredInterfaces();
  }

  Future<void> setMobileMonitoring(bool enabled, String? interfaceName) async {
    await _prefs.setBool(keyMobileEnabled, enabled);
    if (interfaceName != null) {
      await _prefs.setString(keyMobileInterface, interfaceName);
    }
    await updateMonitoredInterfaces();
  }

  Future<void> setBluetoothMonitoring(bool enabled, String? interfaceName) async {
    await _prefs.setBool(keyBluetoothEnabled, enabled);
    if (interfaceName != null) {
      await _prefs.setString(keyBluetoothInterface, interfaceName);
    }
    await updateMonitoredInterfaces();
  }

  Future<void> setHotspotMonitoring(bool enabled, String? interfaceName) async {
    await _prefs.setBool(keyHotspotEnabled, enabled);
    if (interfaceName != null) {
      await _prefs.setString(keyHotspotInterface, interfaceName);
    }
    await updateMonitoredInterfaces();
  }

  // Getters for current state
  bool get isServiceEnabled => _prefs.getBool(keyServiceEnabled) ?? false;
  bool get isWifiMonitoring => _prefs.getBool(keyWifiEnabled) ?? false;
  bool get isMobileMonitoring => _prefs.getBool(keyMobileEnabled) ?? false;
  bool get isBluetoothMonitoring => _prefs.getBool(keyBluetoothEnabled) ?? false;
  bool get isHotspotMonitoring => _prefs.getBool(keyHotspotEnabled) ?? false;

  String? get wifiInterface => _prefs.getString(keyWifiInterface);
  String? get mobileInterface => _prefs.getString(keyMobileInterface);
  String? get bluetoothInterface => _prefs.getString(keyBluetoothInterface);
  String? get hotspotInterface => _prefs.getString(keyHotspotInterface);
}
