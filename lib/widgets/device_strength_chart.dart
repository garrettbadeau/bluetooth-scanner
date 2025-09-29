import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_manager.dart';
import '../models/scan_result_model.dart';
import 'package:intl/intl.dart';

class DeviceStrengthChart extends StatelessWidget {
  const DeviceStrengthChart({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BluetoothManager>();
    final results = manager.savedResults;

    if (results.isEmpty) return const Center(child: Text('No data yet'));

    // Group by deviceId
    final deviceMap = <String, List<ScanResultModel>>{};
    for (final entry in results) {
      deviceMap.putIfAbsent(entry.deviceId, () => []).add(entry);
    }

    final List<LineChartBarData> lines = [];
    final List<LegendItem> legendItems = [];

    // Per-device RSSI lines
    deviceMap.forEach((deviceId, entries) {
      final spots = entries.asMap().entries.map((e) {
        return FlSpot(e.key.toDouble(), e.value.rssi.toDouble());
      }).toList();

      final color =
          Colors.primaries[deviceId.hashCode % Colors.primaries.length];
      final name = entries.isNotEmpty
          ? (entries.first.name.isNotEmpty ? entries.first.name : deviceId)
          : deviceId;

      lines.add(
        LineChartBarData(
          spots: spots,
          isCurved: true,
          dotData: FlDotData(show: false),
          color: color,
          barWidth: 2,
        ),
      );

      legendItems.add(LegendItem(color: color, text: name));
    });

    return Column(
      children: [
        // Legend
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Wrap(spacing: 8, runSpacing: 4, children: legendItems),
        ),
        // Chart
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true),
                titlesData: FlTitlesData(
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 5,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        final deviceEntries = results;
                        if (index >= 0 && index < deviceEntries.length) {
                          final ts = deviceEntries[index].scannedAt;
                          return Text(
                            DateFormat('HH:mm:ss').format(ts),
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value % 10 == 0) {
                          return Text(value.toInt().toString());
                        }
                        return const SizedBox.shrink(); // hide other ticks
                      },
                      reservedSize: 40,
                    ),
                  ),
                ),
                lineBarsData: lines,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const LegendItem({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
