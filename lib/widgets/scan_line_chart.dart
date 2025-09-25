import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

class ScanLineChart extends StatefulWidget {
  final Box box;
  const ScanLineChart({super.key, required this.box});

  @override
  State<ScanLineChart> createState() => _ScanLineChartState();
}

class _ScanLineChartState extends State<ScanLineChart> {
  double minX = 0;
  double maxX = 10; // initial visible window
  bool autoScroll = true; // whether to follow new data

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.box.listenable(),
      builder: (context, Box scansBox, _) {
        final data = scansBox.values.toList();

        if (data.isEmpty) return const Center(child: Text('No data yet'));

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

        final scaledRssiSpots = rssiSpots.map((e) {
          final denominator = rssiMax - rssiMin;
          final scaledY = denominator == 0
              ? deviceMax / 2
              : (e.y - rssiMin) / denominator * deviceMax;
          return FlSpot(e.x, scaledY);
        }).toList();

        // window size
        final windowSize = maxX - minX;

        // auto-scroll: if following live data, shift window to latest
        if (autoScroll) {
          maxX = deviceSpots.length - 1;
          minX = maxX - windowSize;
          if (minX < 0) minX = 0;
        }

        final interval = ((maxX - minX) / 5).ceilToDouble();
        final safeInterval = interval > 0 ? interval : 1.0;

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
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final chartWidth = constraints.maxWidth;

                    return GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          final visiblePoints = maxX - minX;
                          final deltaX =
                              -details.primaryDelta! /
                              chartWidth *
                              visiblePoints;
                          minX += deltaX;
                          maxX += deltaX;

                          // clamp to data bounds
                          if (minX < 0) {
                            maxX -= minX;
                            minX = 0;
                          }
                          if (maxX > deviceSpots.length - 1) {
                            minX -= maxX - (deviceSpots.length - 1);
                            maxX = deviceSpots.length - 1;
                          }

                          // disable auto-scroll if user scrolls left
                          autoScroll = maxX >= deviceSpots.length - 1
                              ? true
                              : false;
                        });
                      },
                      onScaleUpdate: (details) {
                        setState(() {
                          final mid = (minX + maxX) / 2;
                          final halfRange = (maxX - minX) / 2 / details.scale;

                          minX = mid - halfRange;
                          maxX = mid + halfRange;

                          // clamp zoom
                          if (minX < 0) {
                            minX = 0;
                          }

                          if (maxX > deviceSpots.length - 1) {
                            maxX = deviceSpots.length - 1;
                          }

                          if (maxX - minX < 3) {
                            maxX = minX + 3;
                          }

                          // if zooming/panning touches right edge, resume auto-scroll
                          autoScroll = maxX >= deviceSpots.length - 1;
                        });
                      },
                      child: LineChart(
                        LineChartData(
                          clipData: FlClipData.all(),
                          minX: minX,
                          maxX: maxX,
                          gridData: FlGridData(show: true),
                          titlesData: FlTitlesData(
                            topTitles: AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval:
                                    safeInterval, // can keep for FlChart spacing
                                getTitlesWidget: (value, meta) {
                                  final leftIndex = minX.toInt();
                                  final rightIndex = maxX.toInt();

                                  int index = value.toInt();
                                  if (index == leftIndex &&
                                      index < timestamps.length) {
                                    return Text(
                                      DateFormat(
                                        'HH:mm',
                                      ).format(timestamps[leftIndex]),
                                    );
                                  }

                                  if (index == rightIndex &&
                                      index < timestamps.length) {
                                    return Text(
                                      DateFormat(
                                        'HH:mm',
                                      ).format(timestamps[rightIndex]),
                                    );
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                interval: (deviceMax / 5).clamp(
                                  1,
                                  double.infinity,
                                ),
                                getTitlesWidget: (value, meta) =>
                                    Text(value.toInt().toString()),
                                reservedSize: 40,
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
                              isCurved: false,
                              color: Colors.blue,
                              barWidth: 0,
                              dotData: FlDotData(show: true),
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
                    );
                  },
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
