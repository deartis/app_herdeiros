import 'package:app_herdeiros/models/household.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:rxdart/rxdart.dart';
import '../models/water_bill_model.dart';
import '../models/maintenance_expense_model.dart';
import '../models/iptu_model.dart';

class ApiService {
  static const base = 'https://jalsl.com/herdeiros';
  static String _token = '';
  static final _changes = StreamController<String>.broadcast();

  static Future<void> login(String token) async {
    final session = await _request('GET', 'session', token: token);
    Household.configure(List<String>.from(session['labels']));
    _token = token;
  }

  static Widget image(
    String url, {
    double? width,
    double? height,
    BoxFit? fit,
    ImageLoadingBuilder? loadingBuilder,
  }) {
    if (!url.startsWith('$base/images/')) return const Icon(Icons.broken_image);
    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: loadingBuilder,
      headers: {'X-Access': _token},
    );
  }

  static Future<dynamic> _request(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? data,
    File? file,
  }) async {
    final client = http.Client();
    try {
      final req = http.Request(method, Uri.parse('$base/$path'))
        ..followRedirects = false;
      req.headers['X-Access'] = token ?? _token;
      if (data != null) {
        req.headers['Content-Type'] = 'application/json';
        req.bodyBytes = utf8.encode(jsonEncode(data));
      }
      if (file != null) req.bodyBytes = await file.readAsBytes();
      final response = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode == 401) {
        throw const FormatException('Código inválido');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('Falha na API (${response.statusCode})');
      }
      if (method != 'GET' && file == null) _changes.add(path.split('/').first);
      return response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } finally {
      client.close();
    }
  }

  Stream<List<T>> _watch<T>(
    String table,
    T Function(Map<String, dynamic>) parse,
  ) {
    return Rx.merge([
          _changes.stream.where((name) => name == table),
          Stream.periodic(const Duration(seconds: 60), (_) => table),
        ])
        .startWith(table)
        .asyncMap((_) async {
          final rows = await _request('GET', table) as List;
          return rows.cast<Map<String, dynamic>>().map(parse).toList();
        })
        .shareReplay(maxSize: 1);
  }
  // --- Water Bills ---

  Stream<List<WaterBill>> getWaterBills() {
    return _watch('water_bills', WaterBill.fromMap);
  }

  Future<void> addWaterBill(WaterBill bill, File? image) async {
    String? imageUrl;
    if (image != null) {
      imageUrl = await uploadImage(image);
    }

    // Recalcular para garantir a ordem e o novo URL da imagem
    final finalBill = WaterBill(
      amount: bill.amount,
      date: bill.date,
      imageUrl: imageUrl,
      isTenantPaying: bill.isTenantPaying,
      distributions: WaterBill.calculateDistributions(
        bill.amount,
        isTenantPaying: bill.isTenantPaying,
        paidBy: bill.paidBy,
      ),
      paidBy: bill.paidBy,
    );

    final data = finalBill.toMap();
    debugPrint("Salvando Conta de Água: $data");

    await _request('POST', 'water_bills', data: data);
  }

  Future<void> updateWaterBill(WaterBill bill, File? newImage) async {
    String? finalImageUrl = bill.imageUrl;

    if (newImage != null) {
      finalImageUrl = await uploadImage(newImage);
    }

    final updatedBill = WaterBill(
      id: bill.id,
      amount: bill.amount,
      date: bill.date,
      imageUrl: finalImageUrl,
      isTenantPaying: bill.isTenantPaying,
      distributions: bill.distributions,
      paidBy: bill.paidBy,
    );

    await _request('PUT', 'water_bills/${bill.id!}', data: updatedBill.toMap());
  }

  Future<void> deleteWaterBill(String id) async {
    await _request('DELETE', 'water_bills/$id');
  }

  // --- Maintenance Expenses ---

  Stream<List<MaintenanceExpense>> getMaintenanceExpenses() {
    return _watch('maintenance_expenses', MaintenanceExpense.fromMap);
  }

  Future<void> addMaintenanceExpense(
    MaintenanceExpense expense,
    List<File> invoiceFiles,
    List<File> serviceFiles,
  ) async {
    List<String> invoiceUrls = [];
    for (var i = 0; i < invoiceFiles.length; i++) {
      String url = await uploadImage(invoiceFiles[i]);
      invoiceUrls.add(url);
    }

    List<String> serviceUrls = [];
    for (var i = 0; i < serviceFiles.length; i++) {
      String url = await uploadImage(serviceFiles[i]);
      serviceUrls.add(url);
    }

    final finalExpense = MaintenanceExpense(
      description: expense.description,
      amount: expense.amount,
      date: expense.date,
      expenseType: expense.expenseType,
      invoiceImages: invoiceUrls,
      serviceImages: serviceUrls,
      distributions: MaintenanceExpense.calculateDistributions(
        expense.amount,
        expense.expenseType,
        paidBy: expense.paidBy,
      ),
      paidBy: expense.paidBy,
    );

    final data = finalExpense.toMap();
    debugPrint("Salvando Gasto de Obra: $data");

    await _request('POST', 'maintenance_expenses', data: data);
  }

  Future<void> updateMaintenanceExpense(
    MaintenanceExpense expense, {
    List<File>? newInvoiceFiles,
    List<File>? newServiceFiles,
  }) async {
    List<String> updatedInvoiceUrls = List.from(expense.invoiceImages);
    List<String> updatedServiceUrls = List.from(expense.serviceImages);

    if (newInvoiceFiles != null && newInvoiceFiles.isNotEmpty) {
      for (var i = 0; i < newInvoiceFiles.length; i++) {
        String url = await uploadImage(newInvoiceFiles[i]);
        updatedInvoiceUrls.add(url);
      }
    }

    if (newServiceFiles != null && newServiceFiles.isNotEmpty) {
      for (var i = 0; i < newServiceFiles.length; i++) {
        String url = await uploadImage(newServiceFiles[i]);
        updatedServiceUrls.add(url);
      }
    }

    final updatedExpense = MaintenanceExpense(
      id: expense.id,
      description: expense.description,
      amount: expense.amount,
      date: expense.date,
      expenseType: expense.expenseType,
      invoiceImages: updatedInvoiceUrls,
      serviceImages: updatedServiceUrls,
      distributions: expense.distributions,
      paidBy: expense.paidBy,
    );

    await _request(
      'PUT',
      'maintenance_expenses/${expense.id!}',
      data: updatedExpense.toMap(),
    );
  }

  Future<void> deleteMaintenanceExpense(String id) async {
    await _request('DELETE', 'maintenance_expenses/$id');
  }

  // --- IPTU Records ---

  Stream<List<IPTURecord>> getIPTURecords() {
    return _watch('iptu_records', IPTURecord.fromMap);
  }

  Future<void> addIPTURecord(IPTURecord record, List<File> imageFiles) async {
    List<String> imageUrls = [];
    for (var i = 0; i < imageFiles.length; i++) {
      String url = await uploadImage(imageFiles[i]);
      imageUrls.add(url);
    }

    final finalRecord = IPTURecord(
      description: record.description,
      amount: record.amount,
      date: record.date,
      iptuType: record.iptuType,
      distributions: IPTURecord.calculateDistributions(
        record.amount,
        record.iptuType,
        paidNames: record.distributions
            .where((d) => d['paid'] == true)
            .map((d) => d['name'] as String)
            .toList(),
      ),
      images: imageUrls,
      paidBy: record.paidBy,
    );

    await _request('POST', 'iptu_records', data: finalRecord.toMap());
  }

  Future<void> updateIPTURecord(
    IPTURecord record, {
    List<File>? newFiles,
  }) async {
    List<String> updatedUrls = List.from(record.images);

    if (newFiles != null && newFiles.isNotEmpty) {
      for (var i = 0; i < newFiles.length; i++) {
        String url = await uploadImage(newFiles[i]);
        updatedUrls.add(url);
      }
    }

    final updatedRecord = IPTURecord(
      id: record.id,
      description: record.description,
      amount: record.amount,
      date: record.date,
      iptuType: record.iptuType,
      distributions: record.distributions,
      images: updatedUrls,
      paidBy: record.paidBy,
    );

    await _request(
      'PUT',
      'iptu_records/${record.id!}',
      data: updatedRecord.toMap(),
    );
  }

  Future<void> deleteIPTURecord(String id) async {
    await _request('DELETE', 'iptu_records/$id');
  }

  // --- Helpers ---

  Future<String> uploadImage(File file) async {
    final result = await _request('POST', 'images', file: file);
    return '$base/images/${result['id']}';
  }
}
