import 'package:app_herdeiros/models/household.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/water_bill_model.dart';
import '../../models/maintenance_expense_model.dart';
import '../../models/iptu_model.dart';
import '../../services/api_service.dart';
import '../../helpers/report_helper.dart';

class GeneralReportScreen extends StatefulWidget {
  const GeneralReportScreen({super.key});

  @override
  State<GeneralReportScreen> createState() => _GeneralReportScreenState();
}

class _GeneralReportScreenState extends State<GeneralReportScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;

  List<WaterBill> _waterBills = [];
  List<MaintenanceExpense> _expenses = [];
  List<IPTURecord> _iptuRecords = [];

  final List<String> _heirs = [Household.second, Household.third, Household.fourth, Household.fifth];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Get data from streams (first emission)
      final waterFuture = _apiService.getWaterBills().first;
      final expenseFuture = _apiService.getMaintenanceExpenses().first;
      final iptuFuture = _apiService.getIPTURecords().first;

      final results = await Future.wait([waterFuture, expenseFuture, iptuFuture]);

      setState(() {
        _waterBills = results[0] as List<WaterBill>;
        _expenses = results[1] as List<MaintenanceExpense>;
        _iptuRecords = results[2] as List<IPTURecord>;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading report data: $e');
      setState(() => _isLoading = false);
    }
  }

  Map<String, Map<String, double>> _calculateStats() {
    final Map<String, Map<String, double>> stats = {};
    for (var heir in _heirs) {
      stats[heir] = {'paid': 0.0, 'pending': 0.0};
    }

    void process(List<Map<String, dynamic>> distributions) {
      for (var d in distributions) {
        final name = d['name'] as String;
        final value = (d['value'] as num).toDouble();
        final isPaid = d['paid'] as bool;

        if (stats.containsKey(name)) {
          if (isPaid) {
            stats[name]!['paid'] = stats[name]!['paid']! + value;
          } else {
            stats[name]!['pending'] = stats[name]!['pending']! + value;
          }
        }
      }
    }

    for (var b in _waterBills) {
      process(b.distributions);
    }
    for (var e in _expenses) {
      process(e.distributions);
    }
    for (var i in _iptuRecords) {
      process(i.distributions);
    }

    return stats;
  }

  Map<String, double> _calculateCategoryTotals() {
    double water = 0;
    double expenses = 0;
    double iptu = 0;

    void sumUnpaid(List<Map<String, dynamic>> distributions, String category) {
      for (var d in distributions) {
        if (d['paid'] == false && _heirs.contains(d['name'])) {
          double val = (d['value'] as num).toDouble();
          if (category == 'water') water += val;
          if (category == 'expenses') expenses += val;
          if (category == 'iptu') iptu += val;
        }
      }
    }

    for (var b in _waterBills) {
      sumUnpaid(b.distributions, 'water');
    }
    for (var e in _expenses) {
      sumUnpaid(e.distributions, 'expenses');
    }
    for (var i in _iptuRecords) {
      sumUnpaid(i.distributions, 'iptu');
    }

    return {'water': water, 'expenses': expenses, 'iptu': iptu};
  }

  @override
  Widget build(BuildContext context) {
    final stats = _calculateStats();
    final categoryTotals = _calculateCategoryTotals();
    double totalPendingGlobal =
        stats.values.fold(0, (sum, s) => sum + s['pending']!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Relatório Geral'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              ReportHelper.generateGeneralStatementReport(
                waterBills: _waterBills,
                expenses: _expenses,
                iptuRecords: _iptuRecords,
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildGlobalHeader(totalPendingGlobal),
                  const SizedBox(height: 16),
                  _buildCategoryTotals(categoryTotals),
                  const SizedBox(height: 24),
                  const Text(
                    'Resumo por Herdeiro',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ..._heirs.map((heir) => _buildHeirCard(heir, stats[heir]!)),
                  const SizedBox(height: 32),
                  _buildHistorySection(),
                ],
              ),
            ),
    );
  }

  Widget _buildCategoryTotals(Map<String, double> totals) {
    return Row(
      children: [
        _buildCategoryCard('Água', totals['water']!, Colors.blue),
        const SizedBox(width: 8),
        _buildCategoryCard('Obras', totals['expenses']!, Colors.orange),
        const SizedBox(width: 8),
        _buildCategoryCard('IPTU', totals['iptu']!, Colors.indigo),
      ],
    );
  }

  Widget _buildCategoryCard(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              child: Text(
                NumberFormat.simpleCurrency(locale: 'pt_BR').format(value),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGlobalHeader(double total) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.indigo, Colors.blue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Total a Receber (${Household.payer})',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            NumberFormat.simpleCurrency(locale: 'pt_BR').format(total),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Soma de todas as pendências atuais',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildHeirCard(String name, Map<String, double> data) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.indigo,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Text(
                  name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Já Pago', data['paid']!, Colors.green),
                _buildStatItem('Pendente', data['pending']!, Colors.red),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, double value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(
          NumberFormat.simpleCurrency(locale: 'pt_BR').format(value),
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quantidade de Registros por Categoria',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ListTile(
          leading: const Icon(Icons.water_drop, color: Colors.blue),
          title: const Text('Contas de Água'),
          trailing: Text('${_waterBills.length}'),
        ),
        ListTile(
          leading: const Icon(Icons.construction, color: Colors.orange),
          title: const Text('Obras e Serviços'),
          trailing: Text('${_expenses.length}'),
        ),
        ListTile(
          leading: const Icon(Icons.account_balance, color: Colors.indigo),
          title: const Text('Registros de IPTU'),
          trailing: Text('${_iptuRecords.length}'),
        ),
      ],
    );
  }
}
