import 'package:flutter/material.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import 'wifi_screen.dart';
import 'mobile_data_screen.dart';
import 'bluetooth_screen.dart';
import 'hotspot_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  bool _isServiceEnabled = false;
  bool _isWifiMonitoring = false;
  bool _isMobileMonitoring = false;
  bool _isBluetoothMonitoring = false;
  bool _isHotspotMonitoring = false;

  Map<String, dynamic> _wifiStatus = {};
  Map<String, dynamic> _mobileStatus = {};
  Map<String, dynamic> _bluetoothStatus = {};
  Map<String, dynamic> _hotspotStatus = {};

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadData();
      // Check and restart service if needed
      speedService.checkAndRestartService();
    }
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    _isServiceEnabled = speedService.isServiceEnabled;
    _isWifiMonitoring = speedService.isWifiMonitoring;
    _isMobileMonitoring = speedService.isMobileMonitoring;
    _isBluetoothMonitoring = speedService.isBluetoothMonitoring;
    _isHotspotMonitoring = speedService.isHotspotMonitoring;

    _wifiStatus = await speedService.getWifiStatus();
    _mobileStatus = await speedService.getMobileDataStatus();
    _bluetoothStatus = await speedService.getBluetoothStatus();
    _hotspotStatus = await speedService.getHotspotStatus();

    // Check service status
    if (_isServiceEnabled) {
      final isRunning = await speedService.isServiceRunning();
      if (!isRunning) {
        await speedService.startService();
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _toggleService(bool value) async {
    setState(() => _isServiceEnabled = value);
    if (value) {
      await speedService.startService();
    } else {
      await speedService.stopService();
    }
  }

  Future<void> _toggleWifiMonitoring(bool value) async {
    setState(() => _isWifiMonitoring = value);
    final interfaceName = _wifiStatus['interface'] as String? ?? 'wlan0';
    await speedService.setWifiMonitoring(value, interfaceName);
  }

  Future<void> _toggleMobileMonitoring(bool value) async {
    setState(() => _isMobileMonitoring = value);
    final interfaceName = _mobileStatus['interface'] as String? ?? 'rmnet_data0';
    await speedService.setMobileMonitoring(value, interfaceName);
  }

  Future<void> _toggleBluetoothMonitoring(bool value) async {
    setState(() => _isBluetoothMonitoring = value);
    final interfaceName = _bluetoothStatus['interface'] as String? ?? 'bt-pan';
    await speedService.setBluetoothMonitoring(value, interfaceName);
  }

  Future<void> _toggleHotspotMonitoring(bool value) async {
    setState(() => _isHotspotMonitoring = value);
    final interfaceName = _hotspotStatus['interface'] as String? ?? 'wlan0';
    await speedService.setHotspotMonitoring(value, interfaceName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.darkBackground, AppColors.darkGreenDark],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.burgundy))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  color: AppColors.burgundy,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 24),
                        _buildMainToggle(),
                        const SizedBox(height: 24),
                        _buildNetworkCards(),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.burgundy, AppColors.burgundyDark]),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.burgundy.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.speed, color: AppColors.textPrimary, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'iSpeed',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'مراقب سرعة الإنترنت',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: _isServiceEnabled
            ? LinearGradient(
                colors: [
                  AppColors.burgundy.withValues(alpha: 0.3),
                  AppColors.darkGreenDark,
                ],
              )
            : null,
        color: _isServiceEnabled ? null : AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: _isServiceEnabled
            ? Border.all(color: AppColors.burgundy.withValues(alpha: 0.5), width: 1)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _isServiceEnabled ? AppColors.burgundy : AppColors.darkGreenLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _isServiceEnabled ? Icons.visibility : Icons.visibility_off,
              color: AppColors.textPrimary,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'عرض السرعة في شريط الحالة',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isServiceEnabled ? 'مفعّل' : 'معطّل',
                  style: TextStyle(
                    color: _isServiceEnabled ? AppColors.success : AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Transform.scale(
            scale: 1.2,
            child: Switch(
              value: _isServiceEnabled,
              onChanged: _toggleService,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'الشبكات',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildNetworkCard(
          icon: Icons.wifi,
          title: 'الواي فاي',
          subtitle: _wifiStatus['connected'] == true
              ? (_wifiStatus['ssid']?.toString().isNotEmpty == true
                  ? _wifiStatus['ssid'].toString()
                  : 'متصل')
              : 'غير متصل',
          isEnabled: _wifiStatus['enabled'] == true,
          isMonitoring: _isWifiMonitoring,
          color: AppColors.wifiColor,
          onTap: () => _navigateToScreen(const WifiScreen()),
          onMonitoringChanged: _toggleWifiMonitoring,
        ),
        _buildNetworkCard(
          icon: Icons.signal_cellular_alt,
          title: 'بيانات الهاتف',
          subtitle: _mobileStatus['connected'] == true
              ? (_mobileStatus['type']?.toString().isNotEmpty == true
                  ? _mobileStatus['type'].toString()
                  : 'متصل')
              : 'غير متصل',
          isEnabled: _mobileStatus['enabled'] == true,
          isMonitoring: _isMobileMonitoring,
          color: AppColors.mobileColor,
          onTap: () => _navigateToScreen(const MobileDataScreen()),
          onMonitoringChanged: _toggleMobileMonitoring,
        ),
        _buildNetworkCard(
          icon: Icons.bluetooth,
          title: 'البلوتوث',
          subtitle: _bluetoothStatus['enabled'] == true ? 'مفعّل' : 'معطّل',
          isEnabled: _bluetoothStatus['enabled'] == true,
          isMonitoring: _isBluetoothMonitoring,
          color: AppColors.bluetoothColor,
          onTap: () => _navigateToScreen(const BluetoothScreen()),
          onMonitoringChanged: _toggleBluetoothMonitoring,
        ),
        _buildNetworkCard(
          icon: Icons.wifi_tethering,
          title: 'نقطة الاتصال',
          subtitle: _hotspotStatus['enabled'] == true
              ? 'مفعّل (${_hotspotStatus['clientCount'] ?? 0} متصل)'
              : 'معطّل',
          isEnabled: _hotspotStatus['enabled'] == true,
          isMonitoring: _isHotspotMonitoring,
          color: AppColors.hotspotColor,
          onTap: () => _navigateToScreen(const HotspotScreen()),
          onMonitoringChanged: _toggleHotspotMonitoring,
        ),
      ],
    );
  }

  Widget _buildNetworkCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isEnabled,
    required bool isMonitoring,
    required Color color,
    required VoidCallback onTap,
    required ValueChanged<bool> onMonitoringChanged,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: isMonitoring
            ? Border.all(color: color.withValues(alpha: 0.5), width: 1)
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withValues(alpha: 0.7)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isEnabled ? AppColors.success : AppColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            subtitle,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'مراقبة',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: isMonitoring,
                        onChanged: onMonitoringChanged,
                        activeTrackColor: color.withValues(alpha: 0.5),
                        thumbColor: WidgetStateProperty.resolveWith((states) {
                          if (states.contains(WidgetState.selected)) {
                            return color;
                          }
                          return AppColors.textMuted;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_left, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToScreen(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    ).then((_) => _loadData());
  }
}
