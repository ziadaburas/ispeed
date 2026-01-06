import 'package:flutter/foundation.dart';
import '../services/preferences_service.dart';
import '../services/speed_service.dart';
import '../models/network_interface.dart';

class AppProvider extends ChangeNotifier {
  final PreferencesService _prefsService;
  late final SpeedService _speedService;
  
  bool _isServiceEnabled = false;
  bool _isWifiMonitoring = false;
  bool _isMobileMonitoring = false;
  bool _isBluetoothMonitoring = false;
  bool _isHotspotMonitoring = false;
  
  bool _isWifiEnabled = false;
  bool _isMobileDataEnabled = false;
  bool _isBluetoothEnabled = false;
  bool _isHotspotEnabled = false;
  
  String? _wifiInterface;
  String? _mobileInterface;
  String? _bluetoothInterface;
  String? _hotspotInterface;
  
  bool _isLoading = true;

  AppProvider(this._prefsService) {
    _speedService = SpeedService(_prefsService);
    _loadSettings();
  }

  // Getters
  bool get isServiceEnabled => _isServiceEnabled;
  bool get isWifiMonitoring => _isWifiMonitoring;
  bool get isMobileMonitoring => _isMobileMonitoring;
  bool get isBluetoothMonitoring => _isBluetoothMonitoring;
  bool get isHotspotMonitoring => _isHotspotMonitoring;
  
  bool get isWifiEnabled => _isWifiEnabled;
  bool get isMobileDataEnabled => _isMobileDataEnabled;
  bool get isBluetoothEnabled => _isBluetoothEnabled;
  bool get isHotspotEnabled => _isHotspotEnabled;
  
  String? get wifiInterface => _wifiInterface;
  String? get mobileInterface => _mobileInterface;
  String? get bluetoothInterface => _bluetoothInterface;
  String? get hotspotInterface => _hotspotInterface;
  
  bool get isLoading => _isLoading;
  
  SpeedService get speedService => _speedService;
  PreferencesService get prefsService => _prefsService;

  Future<void> _loadSettings() async {
    _isServiceEnabled = _prefsService.isServiceEnabled;
    _isWifiMonitoring = _prefsService.isWifiMonitoring;
    _isMobileMonitoring = _prefsService.isMobileMonitoring;
    _isBluetoothMonitoring = _prefsService.isBluetoothMonitoring;
    _isHotspotMonitoring = _prefsService.isHotspotMonitoring;
    
    _wifiInterface = _prefsService.wifiInterface;
    _mobileInterface = _prefsService.mobileInterface;
    _bluetoothInterface = _prefsService.bluetoothInterface;
    _hotspotInterface = _prefsService.hotspotInterface;
    
    _isLoading = false;
    notifyListeners();
    
    // Check current status
    await refreshNetworkStatus();
    
    // Start service if it was enabled
    if (_isServiceEnabled) {
      await _speedService.startService();
    }
  }

  Future<void> refreshNetworkStatus() async {
    _isWifiEnabled = await _speedService.isWifiEnabled();
    _isMobileDataEnabled = await _speedService.isMobileDataEnabled();
    _isBluetoothEnabled = await _speedService.isBluetoothEnabled();
    _isHotspotEnabled = await _speedService.isHotspotEnabled();
    notifyListeners();
  }

  Future<void> toggleService(bool value) async {
    _isServiceEnabled = value;
    await _prefsService.setServiceEnabled(value);
    
    if (value) {
      await _speedService.requestNotificationPermission();
      await _speedService.startService();
    } else {
      await _speedService.stopService();
    }
    
    notifyListeners();
  }

  Future<void> toggleWifiMonitoring(bool value) async {
    _isWifiMonitoring = value;
    await _prefsService.setWifiMonitoring(value);
    
    if (value && _wifiInterface != null) {
      await _prefsService.addMonitoredInterface(_wifiInterface!);
    } else if (_wifiInterface != null) {
      await _prefsService.removeMonitoredInterface(_wifiInterface!);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> toggleMobileMonitoring(bool value) async {
    _isMobileMonitoring = value;
    await _prefsService.setMobileMonitoring(value);
    
    if (value && _mobileInterface != null) {
      await _prefsService.addMonitoredInterface(_mobileInterface!);
    } else if (_mobileInterface != null) {
      await _prefsService.removeMonitoredInterface(_mobileInterface!);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> toggleBluetoothMonitoring(bool value) async {
    _isBluetoothMonitoring = value;
    await _prefsService.setBluetoothMonitoring(value);
    
    if (value && _bluetoothInterface != null) {
      await _prefsService.addMonitoredInterface(_bluetoothInterface!);
    } else if (_bluetoothInterface != null) {
      await _prefsService.removeMonitoredInterface(_bluetoothInterface!);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> toggleHotspotMonitoring(bool value) async {
    _isHotspotMonitoring = value;
    await _prefsService.setHotspotMonitoring(value);
    
    if (value && _hotspotInterface != null) {
      await _prefsService.addMonitoredInterface(_hotspotInterface!);
    } else if (_hotspotInterface != null) {
      await _prefsService.removeMonitoredInterface(_hotspotInterface!);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> setWifiInterface(String? value) async {
    if (_wifiInterface != null) {
      await _prefsService.removeMonitoredInterface(_wifiInterface!);
    }
    
    _wifiInterface = value;
    await _prefsService.setWifiInterface(value);
    
    if (value != null && _isWifiMonitoring) {
      await _prefsService.addMonitoredInterface(value);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> setMobileInterface(String? value) async {
    if (_mobileInterface != null) {
      await _prefsService.removeMonitoredInterface(_mobileInterface!);
    }
    
    _mobileInterface = value;
    await _prefsService.setMobileInterface(value);
    
    if (value != null && _isMobileMonitoring) {
      await _prefsService.addMonitoredInterface(value);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> setBluetoothInterface(String? value) async {
    if (_bluetoothInterface != null) {
      await _prefsService.removeMonitoredInterface(_bluetoothInterface!);
    }
    
    _bluetoothInterface = value;
    await _prefsService.setBluetoothInterface(value);
    
    if (value != null && _isBluetoothMonitoring) {
      await _prefsService.addMonitoredInterface(value);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  Future<void> setHotspotInterface(String? value) async {
    if (_hotspotInterface != null) {
      await _prefsService.removeMonitoredInterface(_hotspotInterface!);
    }
    
    _hotspotInterface = value;
    await _prefsService.setHotspotInterface(value);
    
    if (value != null && _isHotspotMonitoring) {
      await _prefsService.addMonitoredInterface(value);
    }
    
    await _speedService.updateMonitoredInterfaces();
    notifyListeners();
  }

  void updateWifiStatus(bool enabled) {
    _isWifiEnabled = enabled;
    notifyListeners();
  }

  void updateMobileDataStatus(bool enabled) {
    _isMobileDataEnabled = enabled;
    notifyListeners();
  }

  void updateBluetoothStatus(bool enabled) {
    _isBluetoothEnabled = enabled;
    notifyListeners();
  }

  void updateHotspotStatus(bool enabled) {
    _isHotspotEnabled = enabled;
    notifyListeners();
  }

  List<UsageData> getUsageHistory(NetworkType type, {int days = 7}) {
    return _prefsService.getUsageHistory(type, days);
  }

  UsageData getTodayUsage(NetworkType type) {
    return _prefsService.getTodayUsage(type);
  }
}
