import 'package:hive/hive.dart';

part 'scan_result_model.g.dart';

@HiveType(typeId: 0)
class ScanResultModel {
  @HiveField(0)
  final String deviceId;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int rssi;

  @HiveField(3)
  final DateTime timestamp;

  @HiveField(4)
  final DateTime scannedAt;

  ScanResultModel({
    required this.deviceId,
    required this.name,
    required this.rssi,
    required this.timestamp,
    required this.scannedAt,
  });
}
