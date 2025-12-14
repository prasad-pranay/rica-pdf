import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';

class BarItem {
  final String label;
  final double value;
  final Color color;

  BarItem({required this.label, required this.value, required this.color});
}

Widget buildBarChart(List<BarItem> items) {
  return BarChart(
    BarChartData(
      alignment: BarChartAlignment.spaceAround,
      borderData: FlBorderData(show: false),
      gridData: FlGridData(show: false),
      // ✅ Show titles on axes
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            getTitlesWidget: (value, meta) {
              if (value.toInt() < 0 || value.toInt() >= items.length) {
                return const SizedBox();
              }
              return Text(
                items[value.toInt()].label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),

        // ✅ Y-axis numbering
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (value, meta) {
              return Text(
                value.toInt().toString(),
                style: const TextStyle(fontSize: 11),
              );
            },
          ),
        ),

        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),

      // Bars
      barGroups: List.generate(items.length, (i) {
        return BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: items[i].value,
              color: items[i].color,
              width: 18,
              borderRadius: BorderRadius.circular(6),
            ),
          ],
        );
      }),
    ),
  );
}
