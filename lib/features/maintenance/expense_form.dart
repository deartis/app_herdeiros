import 'package:app_herdeiros/models/household.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import '../../services/api_service.dart';
import '../../models/maintenance_expense_model.dart';

class MaintenanceExpenseForm extends StatefulWidget {
  final MaintenanceExpense? expense;
  const MaintenanceExpenseForm({super.key, this.expense});

  @override
  State<MaintenanceExpenseForm> createState() => _MaintenanceExpenseFormState();
}

class _MaintenanceExpenseFormState extends State<MaintenanceExpenseForm> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _expenseType = 'geral';

  // New files
  final List<File> _invoiceImages = [];
  final List<File> _serviceImages = [];

  // Existing images (URLs)
  List<String> _existingInvoiceImages = [];
  List<String> _existingServiceImages = [];

  bool _isLoading = false;
  String _paidBy = Household.payer;
  final ApiService _apiService = ApiService();
  final List<String> _heirs = [
    Household.payer,
    Household.second,
    Household.third,
    Household.fourth,
    Household.fifth,
  ];

  final CurrencyTextInputFormatter _amountFormatter =
      CurrencyTextInputFormatter.currency(
        locale: 'pt_BR',
        symbol: 'R\$',
        decimalDigits: 2,
      );

  @override
  void initState() {
    super.initState();
    if (widget.expense != null) {
      _descriptionController.text = widget.expense!.description;
      _amountController.text = _amountFormatter.formatDouble(
        widget.expense!.amount,
      );
      _selectedDate = widget.expense!.date;
      _expenseType = widget.expense!.expenseType;
      _paidBy = widget.expense!.paidBy;
      _existingInvoiceImages = List.from(widget.expense!.invoiceImages);
      _existingServiceImages = List.from(widget.expense!.serviceImages);
    }
  }

  Future<void> _pickImage(bool isInvoice, ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        if (isInvoice) {
          _invoiceImages.add(File(pickedFile.path));
        } else {
          _serviceImages.add(File(pickedFile.path));
        }
      });
    }
  }

  void _showImageSourceActionSheet(bool isInvoice) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeria'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(isInvoice, ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Câmera'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(isInvoice, ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final amount = _amountFormatter.getUnformattedValue().toDouble();

      if (widget.expense != null) {
        // Update
        List<Map<String, dynamic>> distributions =
            widget.expense!.distributions;
        if (widget.expense!.amount != amount ||
            widget.expense!.expenseType != _expenseType) {
          distributions = MaintenanceExpense.calculateDistributions(
            amount,
            _expenseType,
          );
        }

        final updatedExpense = MaintenanceExpense(
          id: widget.expense!.id,
          description: _descriptionController.text,
          amount: amount,
          date: _selectedDate,
          expenseType: _expenseType,
          invoiceImages: _existingInvoiceImages, // URLs mantidas
          serviceImages: _existingServiceImages, // URLs mantidas
          distributions: distributions,
          paidBy: _paidBy,
        );

        await _apiService.updateMaintenanceExpense(
          updatedExpense,
          newInvoiceFiles: _invoiceImages,
          newServiceFiles: _serviceImages,
        );
        if (mounted) Navigator.pop(context, updatedExpense);
      } else {
        // Create
        final expense = MaintenanceExpense(
          description: _descriptionController.text,
          amount: amount,
          date: _selectedDate,
          expenseType: _expenseType,
          invoiceImages: [],
          serviceImages: [],
          distributions: [],
          paidBy: _paidBy,
        );
        await _apiService.addMaintenanceExpense(
          expense,
          _invoiceImages,
          _serviceImages,
        );
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Erro ao salvar: $e')));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.expense != null ? 'Atualizar Gasto' : 'Registrar Gasto',
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'O que foi feito?',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Informe a descrição'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _amountController,
                      decoration: const InputDecoration(
                        labelText: 'Valor Total (R\$)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [_amountFormatter],
                      validator: (value) => value == null || value.isEmpty
                          ? 'Informe o valor'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _paidBy,
                      decoration: const InputDecoration(
                        labelText: 'Quem Pagou Totalmente?',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                      items: _heirs.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _paidBy = newValue!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _expenseType,
                      decoration: const InputDecoration(
                        labelText: 'Local do Serviço / Divisão',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.home_work),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'geral',
                          child: Text('Geral (5 Herdeiros)'),
                        ),
                        DropdownMenuItem(
                          value: 'fundos',
                          child: Text('Casa dos Fundos (2 Irmãos)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _expenseType = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      title: const Text('Data do Serviço'),
                      subtitle: Text(
                        DateFormat('dd/MM/yyyy').format(_selectedDate),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                    ),
                    const Divider(height: 32),
                    _buildImageSection(
                      'Notas Fiscais',
                      _existingInvoiceImages,
                      _invoiceImages,
                      true,
                    ),
                    const Divider(height: 32),
                    _buildImageSection(
                      'Fotos do Serviço',
                      _existingServiceImages,
                      _serviceImages,
                      false,
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _saveExpense,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        widget.expense != null
                            ? 'ATUALIZAR GASTO'
                            : 'SALVAR GASTO',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildImageSection(
    String title,
    List<String> existingImages,
    List<File> newImages,
    bool isInvoice,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.add_a_photo, color: Colors.blue),
              onPressed: () => _showImageSourceActionSheet(isInvoice),
            ),
          ],
        ),
        if (existingImages.isEmpty && newImages.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              'Nenhuma foto adicionada',
              style: TextStyle(color: Colors.grey),
            ),
          )
        else
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...existingImages.map(
                  (imageUrl) => Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ApiService.image(
                            imageUrl,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.red,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.white,
                              ),
                              onPressed: () => setState(
                                () => existingImages.remove(imageUrl),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ...newImages.map(
                  (file) => Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            file,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.red,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(
                                Icons.close,
                                size: 16,
                                color: Colors.white,
                              ),
                              onPressed: () =>
                                  setState(() => newImages.remove(file)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
