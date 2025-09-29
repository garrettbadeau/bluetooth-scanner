import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../providers/bluetooth_manager.dart';
import '../models/scan_result_model.dart';
import 'package:intl/intl.dart';

class SummaryChart extends StatelessWidget {
  const SummaryChart({super.key});

  @override
  Widget build(BuildContext context) {
    final manager = context.watch<BluetoothManager>();
    final results = manager.savedResults;

    if (results.isEmpty) return const Center(child: Text('No data yet'));

    // Group by scannedAt timestamp
    final avgPerScan = <DateTime, List<ScanResultModel>>{};
    for (final entry in results) {
      avgPerScan.putIfAbsent(entry.scannedAt, () => []).add(entry);
    }

    final sortedTimes = avgPerScan.keys.toList()..sort();

    final avgRssiSpots = <FlSpot>[];
    final deviceCountSpots = <FlSpot>[];

    double rssiMin = double.infinity;
    double rssiMax = double.negativeInfinity;
    double deviceMax = 0;

    for (var i = 0; i < sortedTimes.length; i++) {
      final entries = avgPerScan[sortedTimes[i]]!;
      final avgRssi =
          entries.map((e) => e.rssi).fold(0.0, (a, b) => a + b) /
          entries.length;
      final deviceCount = entries.length.toDouble();

      rssiMin = avgRssi < rssiMin ? avgRssi : rssiMin;
      rssiMax = avgRssi > rssiMax ? avgRssi : rssiMax;
      deviceMax = deviceCount > deviceMax ? deviceCount : deviceMax;

      avgRssiSpots.add(FlSpot(i.toDouble(), avgRssi));
      deviceCountSpots.add(FlSpot(i.toDouble(), deviceCount));
    }

    // Scale RSSI to device count range
    final scaledRssiSpots = avgRssiSpots.map((e) {
      final denom = rssiMax - rssiMin;
      final scaledY = denom == 0
          ? deviceMax / 2
          : (e.y - rssiMin) / denom * deviceMax;
      return FlSpot(e.x, scaledY);
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              LegendItem(color: Colors.blue, text: 'Device Count'),
              SizedBox(width: 20),
              LegendItem(color: Colors.red, text: 'Avg RSSI'),
            ],
          ),
          Expanded(
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: sortedTimes.length - 1,
                gridData: FlGridData(show: true),
                lineBarsData: [
                  LineChartBarData(
                    spots: deviceCountSpots,
                    color: Colors.blue,
                    isCurved: false,
                    dotData: FlDotData(show: false),
                    barWidth: 2,
                  ),
                  LineChartBarData(
                    spots: scaledRssiSpots,
                    color: Colors.red,
                    isCurved: true,
                    dotData: FlDotData(show: false),
                    barWidth: 2,
                  ),
                ],
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: (deviceMax / 5).clamp(1, double.infinity),
                      getTitlesWidget: (value, meta) => Text(
                        value.toInt().toString(),
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: (deviceMax / 5).clamp(1, double.infinity),
                      getTitlesWidget: (value, meta) {
                        // convert back to RSSI scale
                        final rssiValue =
                            rssiMin + (value / deviceMax) * (rssiMax - rssiMin);
                        return Text(
                          rssiValue.toStringAsFixed(0),
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < sortedTimes.length) {
                          final ts = sortedTimes[index];
                          return Text(
                            '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 10),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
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
