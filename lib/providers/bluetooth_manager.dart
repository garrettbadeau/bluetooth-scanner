import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:hive/hive.dart';
import 'package:device_scanner/models/scan_result_model.dart';

class BluetoothManager extends ChangeNotifier {
  final Box<ScanResultModel> _box;
  bool isScanning = false;

  BluetoothManager(this._box);

  Future<void> scanContinuously() async {
    await scanOnce();

    Timer.periodic(const Duration(seconds: 30), (_) async {
      await scanOnce();
    });
  }

  Future<void> scanOnce() async {
    isScanning = true;
    final scannedAt = DateTime.now();

    notifyListeners();

    FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));

    await Future.delayed(const Duration(seconds: 5));

    final results = await FlutterBluePlus.scanResults.first;

    if (results.isEmpty) {
      return;
    }

    final scanResults = results
        .map((r) => formatScanResult(r, scannedAt))
        .toList();
    await _box.addAll(scanResults);
  }

  List<ScanResultModel> get savedResults => _box.values.toList();
  Future<void> clearScans() async {
    await _box.clear();
    notifyListeners();
  }
}

ScanResultModel formatScanResult(ScanResult result, DateTime scannedAt) {
  return ScanResultModel(
    deviceId: result.device.remoteId.str,
    name: result.device.advName,
    rssi: result.rssi,
    timestamp: result.timeStamp,
    scannedAt: scannedAt,
  );
}
