import '../../widgets/update_bar.dart';
import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../reports/water_report_screen.dart';
import '../../models/water_bill_model.dart';
import '../../models/maintenance_expense_model.dart';
import '../water_bill/water_bill_form.dart';
import '../maintenance/expense_form.dart';
import '../maintenance/expense_history_screen.dart';
import '../maintenance/expense_detail_screen.dart';
import '../water_bill/water_bill_detail_screen.dart';
import '../water_bill/water_bill_history_screen.dart';
import '../iptu/iptu_form_screen.dart';
import '../reports/general_report_screen.dart';
import '../../models/iptu_model.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/action_menu_item.dart';

class HomeScreen extends StatefulWidget {

  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ApiService _apiService = ApiService();
  late Stream<List<WaterBill>> _waterBillsStream;
  late Stream<List<MaintenanceExpense>> _maintenanceExpensesStream;
  late Stream<List<IPTURecord>> _iptuStream;

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  void _initStreams() {
    _waterBillsStream = _apiService.getWaterBills();
    _maintenanceExpensesStream = _apiService.getMaintenanceExpenses();
    _iptuStream = _apiService.getIPTURecords();
  }

  Future<void> _handleRefresh() async {
    setState(() {
      _initStreams();
    });
    // Aguarda um pouco para dar o feedback visual
    await Future.delayed(const Duration(seconds: 1));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: RefreshIndicator(
        onRefresh: _handleRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroSection(),
                    const SizedBox(height: 24),
                    _buildSectionHeader(
                      context,
                      'Contas de Água Recentes',
                      Icons.water_drop_outlined,
                      Colors.blue,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const WaterBillHistoryScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildWaterBillsList(),
                    const SizedBox(height: 32),
                    _buildSectionHeader(
                      context,
                      'Obras e Serviços',
                      Icons.construction_outlined,
                      Colors.orange,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ExpenseHistoryScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildExpensesList(),
                    const SizedBox(height: 32),
                    _buildSectionHeader(
                      context,
                      'IPTU',
                      Icons.account_balance_outlined,
                      Colors.indigo,
                      () {
                        // Poderia abrir um histórico de IPTU aqui
                      },
                    ),
                    const SizedBox(height: 12),
                    _buildIPTUList(),
                    const SizedBox(height: 100), // Espaço para o FAB único
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _buildFABs(context),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 120.0,
      floating: false,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.indigo,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(start: 16, bottom: 16),
        title: const Text(
          'Gestão de Patrimônio',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Colors.indigo, Color(0xFF3F51B5)],
            ),
          ),
        ),
      ),
      actions: [
        if (Platform.isAndroid) IconButton(tooltip: "Verificar atualizações", icon: const Icon(Icons.system_update, color: Colors.white), onPressed: () => UpdateBar.check.value++),
          IconButton(
            icon: const Icon(Icons.assessment, color: Colors.white),
            tooltip: 'Relatório Geral',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const GeneralReportScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _handleRefresh,
          ),
      ],
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bem-vindo de volta!',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 4),
          const Text(
            'Resumo da Herança',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.indigo,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildMetric(Icons.analytics, 'Controle Total', Colors.green),
              const SizedBox(width: 20),
              _buildMetric(Icons.people, '5 Herdeiros', Colors.blue),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 10),
          StreamBuilder<List<WaterBill>>(
            stream: _waterBillsStream,
            builder: (context, waterSnapshot) {
              return StreamBuilder<List<MaintenanceExpense>>(
                stream: _maintenanceExpensesStream,
                builder: (context, expSnapshot) {
                  double totalWater = 0;
                  double totalExp = 0;
                  if (waterSnapshot.hasData) {
                    totalWater = waterSnapshot.data!.fold(
                      0,
                      (sum, item) => sum + item.amount,
                    );
                  }
                  if (expSnapshot.hasData) {
                    totalExp = expSnapshot.data!.fold(
                      0,
                      (sum, item) => sum + item.amount,
                    );
                  }
                  return StreamBuilder<List<IPTURecord>>(
                    stream: _iptuStream,
                    builder: (context, iptuSnapshot) {
                      double totalIptu = 0;
                      if (iptuSnapshot.hasData) {
                        totalIptu = iptuSnapshot.data!.fold(0, (sum, item) => sum + item.amount);
                      }
                      double grandTotal = totalWater + totalExp + totalIptu;

                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildFinancialItem('Água', totalWater, Colors.blue),
                          _buildFinancialItem('Obras', totalExp, Colors.orange),
                          _buildFinancialItem('IPTU', totalIptu, Colors.indigo),
                          _buildFinancialItem('Total', grandTotal, Colors.green),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildMetric(IconData icon, String label, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildFinancialItem(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          NumberFormat.simpleCurrency(locale: 'pt_BR').format(value),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            'Ver tudo',
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildWaterBillsList() {

    return StreamBuilder<List<WaterBill>>(
      stream: _waterBillsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyStateWidget(message: 'Nenhuma conta de água registrada.');
        }

        final bills = snapshot.data!.take(3).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.assessment),
                  label: const Text('Relatório'),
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
            ...bills.map((bill) => _buildWaterBillCard(bill)),
          ],
        );
      },
    );
  }

  Widget _buildWaterBillCard(WaterBill bill) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.water_drop, color: Colors.blue),
        ),
        title: Text(
          NumberFormat.simpleCurrency(locale: 'pt_BR').format(bill.amount),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        subtitle: Text(DateFormat('dd/MM/yyyy').format(bill.date)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => WaterBillDetailScreen(bill: bill),
          ),
        ),
      ),
    );
  }

  Widget _buildExpensesList() {

    return StreamBuilder<List<MaintenanceExpense>>(
      stream: _maintenanceExpensesStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyStateWidget(message: 'Nenhuma obra ou serviço registrado.');
        }

        final expenses = snapshot.data!.take(3).toList();
        return Column(
          children: expenses.map((exp) => _buildExpenseCard(exp)).toList(),
        );
      },
    );
  }

  Widget _buildExpenseCard(MaintenanceExpense expense) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.build_circle, color: Colors.orange),
        ),
        title: Text(
          expense.description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          '${NumberFormat.simpleCurrency(locale: 'pt_BR').format(expense.amount)} • ${DateFormat('dd/MM/yyyy').format(expense.date)}',
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ExpenseDetailScreen(expense: expense),
          ),
        ),
      ),
    );
  }

  Widget _buildIPTUList() {

    return StreamBuilder<List<IPTURecord>>(
      stream: _iptuStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const EmptyStateWidget(message: 'Nenhum registro de IPTU encontrado.');
        }

        final records = snapshot.data!.take(3).toList();
        return Column(
          children: records.map((rec) => _buildIPTUCard(rec)).toList(),
        );
      },
    );
  }

  Widget _buildIPTUCard(IPTURecord record) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.indigo.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.account_balance, color: Colors.indigo),
        ),
        title: Text(
          record.description,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Text(
          '${NumberFormat.simpleCurrency(locale: 'pt_BR').format(record.amount)} • ${_getTypeLabel(record.iptuType)}',
        ),
        trailing: const Icon(Icons.edit, color: Colors.grey, size: 20),
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => IPTUFormScreen(record: record)),
          );
          _handleRefresh();
        },
      ),
    );
  }

  String _getTypeLabel(String type) {
    return type == 'fundos' ? 'Fundos' : 'Frente';
  }



  Widget _buildFABs(BuildContext context) {
    return FloatingActionButton(
      onPressed: () => _showActionMenu(context),
      backgroundColor: Colors.indigo,
      elevation: 6,
      child: Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.indigo, Colors.blue],
          ),
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
    );
  }

  void _showActionMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(30),
            topRight: Radius.circular(30),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'O que deseja registrar?',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 24),
            ActionMenuItem(
              icon: Icons.water_drop,
              color: Colors.blue,
              title: 'Conta de Água',
              subtitle: 'Registro mensal das casas/comércios',
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WaterBillForm()),
                );
                _handleRefresh();
              },
            ),
            const SizedBox(height: 16),
            ActionMenuItem(
              icon: Icons.account_balance,
              color: Colors.indigo,
              title: 'Parcela de IPTU',
              subtitle: 'Entrada das parcelas anuais',
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const IPTUFormScreen()),
                );
                _handleRefresh();
              },
            ),
            const SizedBox(height: 16),
            ActionMenuItem(
              icon: Icons.construction,
              color: Colors.orange,
              title: 'Nova Obra ou Serviço',
              subtitle: 'Manutenção, reformas ou serviços gerais',
              onTap: () async {
                Navigator.pop(context);
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MaintenanceExpenseForm(),
                  ),
                );
                _handleRefresh();
              },
            ),
          ],
        ),
      ),
    );
  }

}
