import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/water_bill_model.dart';
import '../models/maintenance_expense_model.dart';

class DashboardChart extends StatelessWidget {
  final List<WaterBill> waterBills;
  final List<MaintenanceExpense> expenses;

  const DashboardChart({
    super.key,
    required this.waterBills,
    required this.expenses,
  });

  @override
  Widget build(BuildContext context) {
    // Agrupar dados por mês (últimos 6 meses)
    final now = DateTime.now();
    final last6Months = List.generate(6, (i) {
      return DateTime(now.year, now.month - (5 - i), 1);
    });

    final monthlyData = last6Months.map((month) {
      final monthStr = DateFormat('MMM').format(month);

      double totalWater = waterBills
          .where(
            (b) => b.date.year == month.year && b.date.month == month.month,
          )
          .fold(0.0, (sum, item) => sum + item.amount);

      double totalExpenses = expenses
          .where(
            (e) => e.date.year == month.year && e.date.month == month.month,
          )
          .fold(0.0, (sum, item) => sum + item.amount);

      return _ChartData(monthStr, totalWater, totalExpenses);
    }).toList();

    double maxVal = 0;
    for (var d in monthlyData) {
      if (d.water > maxVal) maxVal = d.water;
      if (d.maintenance > maxVal) maxVal = d.maintenance;
    }
    maxVal = (maxVal * 1.2).clamp(100, double.infinity);

    return Container(
      height: 200,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxVal,
          barTouchData: BarTouchData(enabled: true),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() < 0 ||
                      value.toInt() >= monthlyData.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(
                      monthlyData[value.toInt()].label,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  );
                },
              ),
            ),
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(monthlyData.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: monthlyData[i].water,
                  color: Colors.blue,
                  width: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                BarChartRodData(
                  toY: monthlyData[i].maintenance,
                  color: Colors.orange,
                  width: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _ChartData {
  final String label;
  final double water;
  final double maintenance;

  _ChartData(this.label, this.water, this.maintenance);
}
