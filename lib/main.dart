import 'package:flutter/material.dart';
import 'permissions/permissions.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';
import 'widgets/scan_line.dart';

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
        print('No devices found.');
        return;
      }

      final scanEntry = {
        'timestamp': DateTime.now().toIso8601String(),
        'deviceCount': results.length,
        'avgRssi':
            results.map((r) => r.rssi).reduce((a, b) => a + b) / results.length,
      };

      box.add(scanEntry);
      print('The box has: ${box.length}');

      setState(() {
        _lastDevices = results.map((r) {
          return {
            'id': r.device.remoteId.str, // device identifier
            'rssi': r.rssi,
          };
        }).toList();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bluetooth Scanner')),
      body: SafeArea(
        child: Column(
          children: [
            // Chart section
            const Expanded(flex: 2, child: ScanLineChart()),

            Expanded(
              flex: 1,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Nearby Devices',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _lastDevices.isEmpty
                          ? const Center(
                              child: Text(
                                'No devices found in last scan.',
                                style: TextStyle(color: Colors.grey),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _lastDevices.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: Colors.grey.shade300,
                              ),
                              itemBuilder: (context, index) {
                                final device = _lastDevices[index];
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('Device: ${device['id']}'),
                                  subtitle: Text('RSSI: ${device['rssi']} dBm'),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
