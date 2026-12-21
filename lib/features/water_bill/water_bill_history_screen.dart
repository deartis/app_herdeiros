import 'package:app_herdeiros/models/household.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/water_bill_model.dart';
import '../../services/api_service.dart';
import 'water_bill_detail_screen.dart';
import '../reports/water_report_screen.dart';

class WaterBillHistoryScreen extends StatelessWidget {
  const WaterBillHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ApiService apiService = ApiService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico de Contas de Água'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.assessment),
            tooltip: 'Relatório geral',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const WaterReportScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<WaterBill>>(
        stream: apiService.getWaterBills(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Nenhuma conta registrada ainda.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          final bills = snapshot.data!;

          // calculate total for heirs only using current split rule (excluding A)
          double totalHeirs = 0;
          for (var bill in bills) {
            final shares = WaterBill.heirShares(bill.amount);
            totalHeirs += shares.entries
                .where((e) => e.key != Household.payer)
                .fold(0.0, (a, b) => a + b.value);
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 16,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total a cobrar (irmãos):',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      NumberFormat.simpleCurrency(locale: 'pt_BR').format(totalHeirs),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: bills.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final bill = bills[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: const CircleAvatar(
                          backgroundColor: Colors.blue,
                          child: Icon(Icons.water_drop, color: Colors.white),
                        ),
                        title: Text(
                          NumberFormat.simpleCurrency(locale: 'pt_BR').format(bill.amount),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        subtitle: Text(
                          DateFormat('dd/MM/yyyy').format(bill.date),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  WaterBillDetailScreen(bill: bill),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
