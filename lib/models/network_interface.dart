enum NetworkType {
  wifi,
  mobileData,
  bluetooth,
  hotspot,
}

class NetworkInterface {
  final NetworkType type;
  final String name;
  final String displayName;
  final bool isEnabled;
  final bool isMonitoring;
  final String? interfaceName;

  NetworkInterface({
    required this.type,
    required this.name,
    required this.displayName,
    this.isEnabled = false,
    this.isMonitoring = false,
    this.interfaceName,
  });

  NetworkInterface copyWith({
    NetworkType? type,
    String? name,
    String? displayName,
    bool? isEnabled,
    bool? isMonitoring,
    String? interfaceName,
  }) {
    return NetworkInterface(
      type: type ?? this.type,
      name: name ?? this.name,
      displayName: displayName ?? this.displayName,
      isEnabled: isEnabled ?? this.isEnabled,
      isMonitoring: isMonitoring ?? this.isMonitoring,
      interfaceName: interfaceName ?? this.interfaceName,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type.index,
      'name': name,
      'displayName': displayName,
      'isEnabled': isEnabled,
      'isMonitoring': isMonitoring,
      'interfaceName': interfaceName,
    };
  }

  factory NetworkInterface.fromJson(Map<String, dynamic> json) {
    return NetworkInterface(
      type: NetworkType.values[json['type'] as int],
      name: json['name'] as String,
      displayName: json['displayName'] as String,
      isEnabled: json['isEnabled'] as bool? ?? false,
      isMonitoring: json['isMonitoring'] as bool? ?? false,
      interfaceName: json['interfaceName'] as String?,
    );
  }
}

class UsageData {
  final DateTime date;
  final int downloadBytes;
  final int uploadBytes;
  final NetworkType networkType;

  UsageData({
    required this.date,
    required this.downloadBytes,
    required this.uploadBytes,
    required this.networkType,
  });

  int get totalBytes => downloadBytes + uploadBytes;

  String get formattedDownload => _formatBytes(downloadBytes);
  String get formattedUpload => _formatBytes(uploadBytes);
  String get formattedTotal => _formatBytes(totalBytes);

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
