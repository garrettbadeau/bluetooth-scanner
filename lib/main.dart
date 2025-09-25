import 'package:flutter/material.dart';
import 'permissions/permissions.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';
import 'widgets/scan_line_chart.dart';
import 'widgets/device_list.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await requestBluetoothAndStoragePermissions();

  await Hive.initFlutter();

  await Hive.openBox('scans');

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Device Scanner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Map<String, dynamic>> _lastDevices = [];

  @override
  void initState() {
    super.initState();
    scanContinuously();
  }

  void scanContinuously() {
    final box = Hive.box('scans');

    Timer.periodic(const Duration(seconds: 10), (_) async {
      FlutterBluePlus.startScan(timeout: const Duration(seconds: 5));

      await Future.delayed(const Duration(seconds: 5));

      final results = await FlutterBluePlus.scanResults.first;

      if (results.isEmpty) {
        return;
      }

      final scanEntry = formatBoxEntry(results);
      box.add(scanEntry);

      setState(() {
        _lastDevices = results.map((r) => formatDevice(r)).toList();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final box = Hive.box('scans');

    return Scaffold(
      appBar: AppBar(title: const Text('Bluetooth Scanner')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(flex: 2, child: ScanLineChart(box: box)),
            Expanded(flex: 1, child: DeviceList(devices: _lastDevices)),
          ],
        ),
      ),
    );
  }
}

Map<String, dynamic> formatBoxEntry(List<ScanResult> results) {
  final avgRssi =
      results.map((r) => r.rssi).reduce((a, b) => a + b) / results.length;

  return {
    'timestamp': DateTime.now().toIso8601String(),
    'deviceCount': results.length,
    'avgRssi': avgRssi,
  };
}

Map<String, dynamic> formatDevice(ScanResult r) {
  return {
    'name': r.device.advName.isNotEmpty ? r.device.advName : r.device.remoteId,
    'rssi': r.rssi,
  };
}
