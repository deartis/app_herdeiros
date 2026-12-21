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

    // aggregate portions for: B + 3 irmãs (excluindo A e casas externas)
    final Map<String, double> totals = {
      Household.second: 0.0,
      Household.third: 0.0,
      Household.fourth: 0.0,
      Household.fifth: 0.0,
    };
    for (var bill in bills) {
      final distributions = WaterBill.calculateDistributions(bill.amount);
      for (var d in distributions) {
        final name = d['name'] as String?;
        final value = d['value'] as double?;
        if (name != null && totals.containsKey(name)) {
          totals[name] = totals[name]! + (value ?? 0.0);
        }
      }
    }
    final double reportTotal = totals.values.fold(0.0, (a, b) => a + b);

    // Calculate total bills amount
    final double totalBillsAmount = bills.fold(
      0.0,
      (sum, bill) => sum + bill.amount,
    );

    // Calculate A's paid amount (1 cota como herdeiro + 2 casas externas = 3/5 = 60%)
    final double payerTotal = totalBillsAmount * 0.6;

    // Calculate tenant's paid amount (1/5 for each bill where isTenantPaying is true)
    final double tenantPaidTotal = bills.fold(
      0.0,
      (sum, bill) => sum + (bill.isTenantPaying ? bill.amount / 5 : 0.0),
    );

    // Calculate final total to charge (excluding tenant's payment)
    final double finalTotalToCharge = reportTotal - tenantPaidTotal;

    // Recalculate distribution based on finalTotalToCharge
    // B: 1 cota (50%), C/D/E: 1/3 cota each (16.67% each)
    final distribution = [
      {'name': Household.second, 'value': finalTotalToCharge * 0.5},
      {'name': Household.third, 'value': finalTotalToCharge / 6},
      {'name': Household.fourth, 'value': finalTotalToCharge / 6},
      {'name': Household.fifth, 'value': finalTotalToCharge / 6},
    ];

    return Padding(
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
                    'Total de Contas de Água: ${currencyFormat.format(totalBillsAmount)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Pago por ${Household.payer}: ${currencyFormat.format(payerTotal)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total Pago pelo Inquilino: ${currencyFormat.format(tenantPaidTotal)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Total a cobrar: ${currencyFormat.format(finalTotalToCharge)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          const Text(
            'Divisão Final',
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
