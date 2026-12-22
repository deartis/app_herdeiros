import 'package:app_herdeiros/models/household.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../helpers/report_helper.dart';
import '../../models/water_bill_model.dart';
import '../../services/api_service.dart';

class WaterReportScreen extends StatelessWidget {
  const WaterReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ApiService apiService = ApiService();

    return StreamBuilder<List<WaterBill>>(
      stream: apiService.getWaterBills(),
      builder: (context, snapshot) {
        // basic scaffold with dynamic share action
        return Scaffold(
          appBar: AppBar(
            title: const Text('Relatório de Água'),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            actions: snapshot.hasData && snapshot.data!.isNotEmpty
                ? [
                    IconButton(
                      icon: const Icon(Icons.share),
                      tooltip: 'Compartilhar relatório',
                      onPressed: () async {
                        await ReportHelper.generateAndShareWaterSummaryReport(
                          snapshot.data!,
                        );
                      },
                    ),
                  ]
                : null,
          ),
          body: _buildBody(snapshot),
        );
      },
    );
  }

  Widget _buildBody(AsyncSnapshot<List<WaterBill>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return Center(child: Text('Erro: ${snapshot.error}'));
    }
    final bills = snapshot.data;
    if (bills == null || bills.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma conta registrada ainda.',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    final currencyFormat = NumberFormat.simpleCurrency(locale: 'pt_BR');

    final summary = WaterSummary(bills);
    final distribution = summary.distribution;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            color: Colors.grey[100],
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Contas de água: ${bills.length}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Pago por ${Household.payer}: ${currencyFormat.format(summary.gross)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Pago pelo Inquilino: ${currencyFormat.format(summary.tenant)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cota de ${Household.payer}: ${currencyFormat.format(summary.own)}',
                  ),
                  Text(
                    'Reembolsado pelos irmãos: ${currencyFormat.format(summary.received)}',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Total a cobrar: ${currencyFormat.format(summary.due)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          const Text(
            'Saldo por irmão',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          DataTable(
            columns: const [
              DataColumn(label: Text('Nome')),
              DataColumn(label: Text('Valor')),
            ],
            rows: distribution.map((e) {
              final name = e['name'] as String? ?? '';
              final value = (e['value'] as double?) ?? 0.0;
              return DataRow(
                cells: [
                  DataCell(Text(name)),
                  DataCell(Text(currencyFormat.format(value))),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
