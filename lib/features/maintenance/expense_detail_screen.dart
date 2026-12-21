import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/maintenance_expense_model.dart';
import '../../services/api_service.dart';
import '../../helpers/report_helper.dart';
import 'expense_form.dart';

class ExpenseDetailScreen extends StatefulWidget {
  final MaintenanceExpense expense;

  const ExpenseDetailScreen({super.key, required this.expense});

  @override
  State<ExpenseDetailScreen> createState() => _ExpenseDetailScreenState();
}

class _ExpenseDetailScreenState extends State<ExpenseDetailScreen> {
  late MaintenanceExpense expense;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    expense = widget.expense;
  }

  Future<void> _togglePayment(int index, bool? value) async {
    setState(() {
      expense.distributions[index]['paid'] = value ?? false;
    });
    try {
      await _apiService.updateMaintenanceExpense(expense);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao atualizar pagamento: $e')),
        );
      }
    }
  }

  void _editExpense() async {
    final updatedExpense = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MaintenanceExpenseForm(expense: expense),
      ),
    );

    if (updatedExpense != null && updatedExpense is MaintenanceExpense) {
      setState(() {
        expense = updatedExpense;
      });
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir Gasto'),
        content: const Text('Tem certeza que deseja excluir este gasto?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext); // Close dialog
              try {
                await _apiService.deleteMaintenanceExpense(expense.id!);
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
        title: const Text('Detalhes do Gasto'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () =>
                ReportHelper.generateAndShareExpenseReport(expense),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'edit') {
                _editExpense();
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
                    Text(
                      expense.description,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Valor: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(expense.amount)}',
                              style: const TextStyle(
                                fontSize: 18,
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person,
                                  size: 14,
                                  color: Colors.orange,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Pagador: ${expense.paidBy}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.orange,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Text(
                          DateFormat('dd/MM/yyyy').format(expense.date),
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Local: ${expense.expenseType == 'fundos' ? 'Casa dos Fundos (2 Irmãos)' : 'Geral (5 Herdeiros)'}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const _SectionTitle(title: 'Divisão de Custos e Pagamentos'),
            Card(
              child: Column(
                children: List.generate(expense.distributions.length, (index) {
                  final e = expense.distributions[index];
                  return CheckboxListTile(
                    title: Text(e['name']),
                    subtitle: Text(
                      NumberFormat.simpleCurrency(
                        locale: 'pt_BR',
                      ).format(e['value'] as double),
                    ),
                    value: e['paid'] ?? false,
                    onChanged: (value) => _togglePayment(index, value),
                    activeColor: Colors.orange,
                  );
                }),
              ),
            ),
            const SizedBox(height: 24),
            if (expense.invoiceImages.isNotEmpty) ...[
              const _SectionTitle(title: 'Notas Fiscais'),
              _ImageGrid(images: expense.invoiceImages),
              const SizedBox(height: 24),
            ],
            if (expense.serviceImages.isNotEmpty) ...[
              const _SectionTitle(title: 'Fotos do Serviço'),
              _ImageGrid(images: expense.serviceImages),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.indigo,
        ),
      ),
    );
  }
}

class _ImageGrid extends StatelessWidget {
  final List<String> images;
  const _ImageGrid({required this.images});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () => _showFullScreenImage(context, images[index]),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ApiService.image(
              images[index],
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
        );
      },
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
