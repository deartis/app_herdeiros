import 'package:app_herdeiros/models/household.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:currency_text_input_formatter/currency_text_input_formatter.dart';
import '../../services/api_service.dart';
import '../../models/iptu_model.dart';

class IPTUFormScreen extends StatefulWidget {
  final IPTURecord? record;
  const IPTUFormScreen({super.key, this.record});

  @override
  State<IPTUFormScreen> createState() => _IPTUFormScreenState();
}

class _IPTUFormScreenState extends State<IPTUFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _iptuType = 'frente'; // 'fundos' or 'frente'

  final List<File> _newImages = [];
  List<String> _existingImages = [];
  bool _isLoading = false;

  final ApiService _apiService = ApiService();

  // Heir lists
  final List<String> _heirsFrente = [Household.payer, Household.second, Household.third, Household.fourth, Household.fifth];
  final List<String> _heirsFundos = [Household.payer, Household.second];

  // Payment status
  final Map<String, bool> _paymentStatus = {};

  final CurrencyTextInputFormatter _amountFormatter =
      CurrencyTextInputFormatter.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _initializeFields();
  }

  void _initializeFields() {
    if (widget.record != null) {
      _descriptionController.text = widget.record!.description;
      _amountController.text = _amountFormatter.formatDouble(widget.record!.amount);
      _selectedDate = widget.record!.date;
      _iptuType = widget.record!.iptuType;
      _existingImages = List.from(widget.record!.images);

      for (var dist in widget.record!.distributions) {
        _paymentStatus[dist['name']] = dist['paid'] ?? false;
      }
    } else {
      _descriptionController.text = 'IPTU ${DateTime.now().year}';
      // Default payment status
      _paymentStatus[Household.payer] = true;
      _paymentStatus[Household.second] = false;
      _paymentStatus[Household.third] = false;
      _paymentStatus[Household.fourth] = false;
      _paymentStatus[Household.fifth] = false;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await ImagePicker().pickImage(source: source);
    if (pickedFile != null) {
      setState(() {
        _newImages.add(File(pickedFile.path));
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

  Future<void> _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final amount = _amountFormatter.getUnformattedValue().toDouble();

      // Sync A as paid always if he's the payer
      _paymentStatus[Household.payer] = true;

      // Prepare distributions
      final currentHeirs = _iptuType == 'fundos' ? _heirsFundos : _heirsFrente;
      final distributions = currentHeirs.map((name) {
        double share = _iptuType == 'fundos' ? amount / 2 : amount / 5;
        return {
          'name': name,
          'value': share,
          'paid': _paymentStatus[name] ?? false,
        };
      }).toList();

      final record = IPTURecord(
        id: widget.record?.id,
        description: _descriptionController.text,
        amount: amount,
        date: _selectedDate,
        iptuType: _iptuType,
        distributions: distributions,
        images: _existingImages,
        paidBy: Household.payer,
      );

      if (widget.record != null) {
        await _apiService.updateIPTURecord(record, newFiles: _newImages);
      } else {
        await _apiService.addIPTURecord(record, _newImages);
      }

      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao salvar: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir Registro?'),
        content: const Text(
          'Tem certeza que deseja apagar este registro de IPTU? Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop(); // Fecha o diálogo

              setState(() => _isLoading = true);
              try {
                // ignore: use_build_context_synchronously
                await _apiService.deleteIPTURecord(widget.record!.id!);
                // ignore: use_build_context_synchronously
                if (!context.mounted) return;
                Navigator.of(context).pop(true); // Fecha a tela
              } catch (e) {
                // ignore: use_build_context_synchronously
                if (!context.mounted) return;
                setState(() => _isLoading = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erro ao excluir: $e')),
                );
              }
            },
            child: const Text(
              'EXCLUIR',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentHeirs = _iptuType == 'fundos' ? _heirsFundos : _heirsFrente;
    final double totalAmount = _amountFormatter.getUnformattedValue().toDouble();
    final double individualShare = _iptuType == 'fundos' ? totalAmount / 2 : totalAmount / 5;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.record != null ? 'Editar IPTU' : 'Registrar IPTU'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          if (widget.record != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
              tooltip: 'Excluir Registro',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Informe a descrição' : null,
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
                      onChanged: (_) => setState(() {}),
                      validator: (value) => value == null || value.isEmpty ? 'Informe o valor' : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Tipo de IPTU',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Frente (5 Herdeiros)'),
                            value: 'frente',
                            // ignore: deprecated_member_use
                            groupValue: _iptuType,
                            // ignore: deprecated_member_use
                            onChanged: (val) => setState(() => _iptuType = val!),
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Fundos (2 Irmãos)'),
                            value: 'fundos',
                            // ignore: deprecated_member_use
                            groupValue: _iptuType,
                            // ignore: deprecated_member_use
                            onChanged: (val) => setState(() => _iptuType = val!),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 32),
                    Text(
                      'Status de Pagamento (Quem já pagou a ${Household.payer}?)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...currentHeirs.map((heir) {
                      bool isPayer = heir == Household.payer;
                      return CheckboxListTile(
                        title: Text(heir),
                        subtitle: Text('Cota: ${NumberFormat.simpleCurrency(locale: 'pt_BR').format(individualShare)}'),
                        value: _paymentStatus[heir] ?? false,
                        onChanged: isPayer ? null : (bool? value) {
                          setState(() {
                            _paymentStatus[heir] = value!;
                          });
                        },
                        secondary: Icon(
                          isPayer ? Icons.star : Icons.person,
                          color: isPayer ? Colors.amber : Colors.indigo,
                        ),
                        activeColor: Colors.green,
                      );
                    }),
                    const Divider(height: 32),
                    _buildImageSection(),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _saveRecord,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: Text(
                        widget.record != null ? 'ATUALIZAR' : 'SALVAR REGISTRO',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildImageSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Documentos / Comprovantes',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.add_a_photo, color: Colors.blue),
              onPressed: _showImageSourceActionSheet,
            ),
          ],
        ),
        if (_existingImages.isEmpty && _newImages.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text('Nenhuma imagem anexada', style: TextStyle(color: Colors.grey)),
          )
        else
          SizedBox(
            height: 100,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ..._existingImages.map((url) => _buildImageThumbnail(url, isNetwork: true)),
                ..._newImages.map((file) => _buildImageThumbnail(file, isNetwork: false)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildImageThumbnail(dynamic source, {required bool isNetwork}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: isNetwork
                ? ApiService.image(source as String, width: 100, height: 100, fit: BoxFit.cover)
                : Image.file(source as File, width: 100, height: 100, fit: BoxFit.cover),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: GestureDetector(
              onTap: () {
                setState(() {
                  if (isNetwork) {
                    _existingImages.remove(source);
                  } else {
                    _newImages.remove(source);
                  }
                });
              },
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
