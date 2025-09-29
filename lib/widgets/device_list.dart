import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_manager.dart';
import 'package:device_scanner/models/scan_result_model.dart';

class DeviceList extends StatelessWidget {
  const DeviceList({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BluetoothManager>(
      builder: (context, manager, _) {
        // Filter devices from the most recent scan session
        final List<ScanResultModel> devices = (() {
          if (manager.savedResults.isEmpty) return <ScanResultModel>[];

          final latestTime = manager.savedResults
              .map((d) => d.scannedAt)
              .reduce((a, b) => a.isAfter(b) ? a : b);

          return manager.savedResults
              .where((d) => d.scannedAt == latestTime)
              .toList();
        })();

        return Container(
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
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: devices.isEmpty
                    ? const Center(
                        child: Text(
                          'No devices found in last scan.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.separated(
                        itemCount: devices.length,
                        separatorBuilder: (_, __) =>
                            Divider(height: 1, color: Colors.grey.shade300),
                        itemBuilder: (context, index) {
                          final device = devices[index];
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text('Device: ${device.name}'),
                            subtitle: Text('RSSI: ${device.rssi} dBm'),
                            trailing: Text(
                              device.timestamp.toLocal().toIso8601String(),
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
