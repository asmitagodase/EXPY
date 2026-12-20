/// Describes an installed UPI application capable of handling `upi://pay`.
class UpiAppInfo {
  const UpiAppInfo({
    required this.packageName,
    required this.appName,
  });

  final String packageName;
  final String appName;

  factory UpiAppInfo.fromMap(Map<dynamic, dynamic> map) {
    return UpiAppInfo(
      packageName: (map['packageName'] as String?) ?? '',
      appName: (map['appName'] as String?) ?? 'UPI App',
    );
  }
}
