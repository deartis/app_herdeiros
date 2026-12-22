import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/water_bill_model.dart';
import '../../services/api_service.dart';
import '../../helpers/report_helper.dart';
import 'water_bill_form.dart';

class WaterBillDetailScreen extends StatefulWidget {
  final WaterBill bill;

  const WaterBillDetailScreen({super.key, required this.bill});

  @override
  State<WaterBillDetailScreen> createState() => _WaterBillDetailScreenState();
}

class _WaterBillDetailScreenState extends State<WaterBillDetailScreen> {
  late WaterBill bill;
  bool _saving = false;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    bill = widget.bill;
  }

  Future<void> _togglePayment(int index, bool? value) async {
    // Clonar as distribuições atuais para modificar apenas o índice desejado
    final List<Map<String, dynamic>> newDistributions =
        List<Map<String, dynamic>>.from(
          bill.distributions.map((item) => Map<String, dynamic>.from(item)),
        );

    if (index < newDistributions.length) {
      newDistributions[index]['paid'] = value ?? false;
    }

    final updatedBill = WaterBill(
      id: bill.id,
      amount: bill.amount,
      date: bill.date,
      imageUrl: bill.imageUrl,
      distributions: newDistributions,
      paidBy: bill.paidBy,
      isTenantPaying: bill.isTenantPaying,
    );

    setState(() {
      _saving = true;
    });

    try {
      await _apiService.updateWaterBill(updatedBill, null);
      if (mounted) setState(() => bill = updatedBill);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao atualizar pagamento: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _editBill() async {
    final updatedBill = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => WaterBillForm(bill: bill)),
    );

    if (updatedBill != null && updatedBill is WaterBill) {
      setState(() {
        bill = updatedBill;
      });
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir Conta'),
        content: const Text('Tem certeza que deseja excluir esta conta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              try {
                await _apiService.deleteWaterBill(bill.id!);
                if (mounted) {
                  Navigator.pop(
                    context,
                  ); // Close detail screen using stable context
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Erro ao excluir: $e')),
                  );
                }
              }
            },
            child: const Text('Excluir', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalhes da Conta de Água'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => ReportHelper.generateAndShareWaterBillReport(bill),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _editBill();
              } else if (value == 'delete') {
                _confirmDelete();
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Editar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Excluir'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Resumo da Conta',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Valor: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(bill.amount)}',
                          style: const TextStyle(
                            fontSize: 22,
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          DateFormat('dd/MM/yyyy').format(bill.date),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 16, color: Colors.blue),
                        const SizedBox(width: 4),
                        Text(
                          'Pagador Integral: ${bill.paidBy}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                    if (bill.isTenantPaying) ...[
                      const SizedBox(height: 8),
                      const Row(
                        children: [
                          Icon(Icons.home_work, size: 16, color: Colors.green),
                          SizedBox(width: 4),
                          Text(
                            'Casa de baixo paga pelo inquilino',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Rateio e reembolsos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: List.generate(bill.distributions.length, (index) {
                  final e = bill.distributions[index];
                  final wasPaid = e['paid'] ?? false;
                  return CheckboxListTile(
                    title: Text(e['name']),
                    subtitle: Text(
                      NumberFormat.simpleCurrency(
                        locale: 'pt_BR',
                      ).format(e['value'] as double),
                    ),
                    value: wasPaid,
                    onChanged:
                        !_saving && WaterBill.siblings.contains(e['name'])
                        ? (value) => _togglePayment(index, value)
                        : null,
                    activeColor: Colors.blue,
                  );
                }),
              ),
            ),
            if (bill.imageUrl != null) ...[
              const SizedBox(height: 24),
              const Text(
                'Foto da Conta',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _showFullScreenImage(context, bill.imageUrl!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ApiService.image(
                    bill.imageUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: InteractiveViewer(child: ApiService.image(imageUrl)),
      ),
    );
  }
}
