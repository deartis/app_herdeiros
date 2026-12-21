import 'package:app_herdeiros/models/household.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import '../../services/api_service.dart';
import '../../models/water_bill_model.dart';

class WaterBillForm extends StatefulWidget {
  final WaterBill? bill;
  const WaterBillForm({super.key, this.bill});

  @override
  State<WaterBillForm> createState() => _WaterBillFormState();
}

class _WaterBillFormState extends State<WaterBillForm> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  File? _image;
  bool _isLoading = false;
  String _paidBy = Household.payer;
  bool _isTenantPaying = true;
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
    if (widget.bill != null) {
      _amountController.text = _amountFormatter.formatDouble(
        widget.bill!.amount,
      );
      _selectedDate = widget.bill!.date;
      _paidBy = widget.bill!.paidBy;
      _isTenantPaying = widget.bill!.isTenantPaying;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _image = File(pickedFile.path);
      });
    }
  }

  void _showImageSourceActionSheet() {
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
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Câmera'),
              onTap: () {
                Navigator.of(context).pop();
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveBill() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final amount = _amountFormatter.getUnformattedValue().toDouble();

      if (widget.bill != null) {
        // Update existing bill
        List<Map<String, dynamic>> distributions = widget.bill!.distributions;
        // Se o valor ou o status do inquilino mudar, recalculamos as distribuições
        if (widget.bill!.amount != amount ||
            widget.bill!.isTenantPaying != _isTenantPaying) {
          distributions = WaterBill.calculateDistributions(
            amount,
            isTenantPaying: _isTenantPaying,
          );
        }

        final updatedBill = WaterBill(
          id: widget.bill!.id,
          amount: amount,
          date: _selectedDate,
          imageUrl: widget.bill!.imageUrl,
          distributions: distributions,
          paidBy: _paidBy,
          isTenantPaying: _isTenantPaying,
        );

        await _apiService.updateWaterBill(updatedBill, _image);
        if (mounted) Navigator.pop(context, updatedBill);
      } else {
        // Create new bill
        final bill = WaterBill(
          amount: amount,
          date: _selectedDate,
          distributions: [], // Calculated in service
          paidBy: _paidBy,
          isTenantPaying: _isTenantPaying,
        );
        await _apiService.addWaterBill(bill, _image);
        if (mounted) Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Error saving bill: $e");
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
      appBar: AppBar(title: const Text('Registrar Conta de Água')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    TextFormField(
                      controller: _amountController,
                      decoration: const InputDecoration(
                        labelText: 'Valor da Conta (R\$)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [_amountFormatter],
                      validator: (value) => value == null || value.isEmpty
                          ? 'Informe o valor'
                          : null,
                    ),
                    const SizedBox(height: 20),
                    SwitchListTile(
                      title: const Text('Casa Alugada (Inquilino Paga)'),
                      subtitle: const Text(
                        'Se marcado, 1 das 5 partes será subtraída do total a pagar pelos herdeiros.',
                      ),
                      value: _isTenantPaying,
                      onChanged: (bool value) {
                        setState(() {
                          _isTenantPaying = value;
                        });
                      },
                      secondary: const Icon(Icons.home_work),
                    ),
                    const SizedBox(height: 20),
                    if (_isTenantPaying)
                      Card(
                        color: Colors.green.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.home_work, color: Colors.green.shade700),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Valor Pago pelo Inquilino',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    _amountController.text.isEmpty
                                        ? 'R\$ 0,00'
                                        : NumberFormat.simpleCurrency(locale: 'pt_BR').format(_amountFormatter.getUnformattedValue() / 5),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<String>(
                      initialValue: _paidBy,
                      decoration: const InputDecoration(
                        labelText: 'Quem Pagou a Conta?',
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
                    const SizedBox(height: 20),
                    ListTile(
                      title: const Text('Data da Conta'),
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
                    const SizedBox(height: 20),
                    const Text(
                      'Foto da Conta:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    _image == null && widget.bill?.imageUrl == null
                        ? ElevatedButton.icon(
                            onPressed: _showImageSourceActionSheet,
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Adicionar Foto'),
                          )
                        : Column(
                            children: [
                              _image != null
                                  ? Image.file(_image!, height: 200)
                                  : (widget.bill?.imageUrl != null
                                        ? ApiService.image(
                                            widget.bill!.imageUrl!,
                                            height: 200,
                                          )
                                        : const SizedBox()),
                              TextButton(
                                onPressed: _showImageSourceActionSheet,
                                child: const Text('Trocar Foto'),
                              ),
                            ],
                          ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _saveBill,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                        widget.bill != null
                            ? 'ATUALIZAR CONTA'
                            : 'SALVAR CONTA',
                        style: const TextStyle(fontSize: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
