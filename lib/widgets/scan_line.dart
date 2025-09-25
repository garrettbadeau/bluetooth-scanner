import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

class ScanLineChart extends StatelessWidget {
  const ScanLineChart({super.key});

  @override
  Widget build(BuildContext context) {
    final box = Hive.box('scans');

    return ValueListenableBuilder(
      valueListenable: box.listenable(),
      builder: (context, Box scansBox, _) {
        final data = scansBox.values.toList();

        if (data.isEmpty) {
          return const Center(child: Text('No data yet'));
        }

        final deviceSpots = <FlSpot>[];
        final rssiSpots = <FlSpot>[];
        final timestamps = <DateTime>[];

        for (int i = 0; i < data.length; i++) {
          final entry = data[i];
          final deviceCount = entry['deviceCount'] as int;
          final avgRssi = entry['avgRssi'] as double;
          final ts = DateTime.parse(entry['timestamp'] as String);

          timestamps.add(ts);
          deviceSpots.add(FlSpot(i.toDouble(), deviceCount.toDouble()));
          rssiSpots.add(FlSpot(i.toDouble(), avgRssi));
        }

        final deviceMax = deviceSpots
            .map((e) => e.y)
            .reduce((a, b) => a > b ? a : b);
        final rssiMin = rssiSpots
            .map((e) => e.y)
            .reduce((a, b) => a < b ? a : b);
        final rssiMax = rssiSpots
            .map((e) => e.y)
            .reduce((a, b) => a > b ? a : b);

        final scaledRssiSpots = rssiSpots
            .map(
              (e) => FlSpot(
                e.x,
                (e.y - rssiMin) / (rssiMax - rssiMin) * deviceMax,
              ),
            )
            .toList();

        final dateFormat = DateFormat('HH:mm:ss');

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  LegendItem(color: Colors.blue, text: 'Number of Devices'),
                  SizedBox(width: 20),
                  LegendItem(
                    color: Colors.red,
                    text: 'Average Signal Strength',
                  ),
                ],
              ),
            ),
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
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: (timestamps.length / 5).ceilToDouble(),
                          getTitlesWidget: (value, meta) {
                            int index = value.toInt();
                            if (index >= 0 && index < timestamps.length) {
                              return Text(dateFormat.format(timestamps[index]));
                            }
                            return const Text('');
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          interval: deviceMax / 5,
                          getTitlesWidget: (value, meta) =>
                              Text(value.toInt().toString()),
                        ),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          interval: deviceMax / 5,
                          getTitlesWidget: (value, meta) {
                            final rssiValue =
                                rssiMin +
                                (value / deviceMax) * (rssiMax - rssiMin);
                            return Text(rssiValue.toStringAsFixed(0));
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: deviceSpots,
                        isCurved: true,
                        color: Colors.blue,
                        barWidth: 2,
                        dotData: FlDotData(show: false),
                      ),
                      LineChartBarData(
                        spots: scaledRssiSpots,
                        isCurved: true,
                        color: Colors.red,
                        barWidth: 2,
                        dotData: FlDotData(show: false),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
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
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }
}
