import 'package:device_scanner/widgets/summary_chart.dart';
import 'package:device_scanner/widgets/device_strength_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'permissions/permissions.dart';
import 'widgets/device_list.dart';
import 'providers/bluetooth_manager.dart';
import 'models/scan_result_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await requestBluetoothAndStoragePermissions();

  await Hive.initFlutter();

  Hive.registerAdapter(ScanResultModelAdapter());
  final box = await Hive.openBox<ScanResultModel>('scans');

  runApp(
    ChangeNotifierProvider(
      create: (_) => BluetoothManager(box),
      child: const MyApp(),
    ),
  );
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
  final PageController _controller = PageController();

  @override
  void initState() {
    super.initState();

    // kick off continuous scan
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BluetoothManager>().scanContinuously();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bluetooth Scanner'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Consumer<BluetoothManager>(
              builder: (_, manager, __) {
                if (manager.isScanning) {
                  return const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.green,
                      strokeWidth: 2,
                    ),
                  );
                } else {
                  return const Icon(
                    Icons.bluetooth_searching,
                    color: Colors.blue,
                  );
                }
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            color: Colors.red,
            tooltip: 'Clear data',
            onPressed: () async {
              final manager = context.read<BluetoothManager>();
              await manager.clearScans();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: PageView(
          controller: _controller,
          children: const [
            DeviceList(), // first page
            DeviceStrengthChart(),
            SummaryChart(),
          ],
        ),
      ),
    );
  }
}
