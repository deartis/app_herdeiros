import 'package:app_herdeiros/models/household.dart';
import 'distribution.dart';

//import 'package:cloud_firestore/cloud_firestore.dart';

class MaintenanceExpense {
  final String? id;
  final String description;
  final double amount;
  final DateTime date;
  final String expenseType; // 'fundos' or 'geral'
  final List<String> invoiceImages;
  final List<String> serviceImages;
  final List<Map<String, dynamic>> distributions;
  final String paidBy;

  MaintenanceExpense({
    this.id,
    required this.description,
    required this.amount,
    required this.date,
    required this.expenseType,
    required this.invoiceImages,
    required this.serviceImages,
    required this.distributions,
    String? paidBy,
  }) : paidBy = paidBy ?? Household.payer;

  factory MaintenanceExpense.fromMap(Map<String, dynamic> data) {
    return MaintenanceExpense(
      id: data['id'],
      description: data['description'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      date: DateTime.parse(data['date'] as String),
      expenseType: data['expense_type'] ?? 'geral',
      invoiceImages: List<String>.from(data['invoice_images'] ?? []),
      serviceImages: List<String>.from(data['service_images'] ?? []),
      distributions: parseDistributions(data['distributions']),
      paidBy: data['paid_by'] ?? Household.payer,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'description': description,
      'amount': amount,
      'date': date.toIso8601String(),
      'expense_type': expenseType,
      'invoice_images': invoiceImages,
      'service_images': serviceImages,
      'distributions': distributions,
      'paid_by': paidBy,
    };
  }

  static List<Map<String, dynamic>> calculateDistributions(
    double totalAmount,
    String type, {
    String? paidBy,
  }) {
    paidBy ??= Household.payer;
    if (type == 'fundos') {
      // Divided by 2 brothers
      double share = totalAmount * 0.50;
      return [
        {
          'name': Household.payer,
          'value': share,
          'paid': paidBy == Household.payer,
        },
        {
          'name': Household.second,
          'value': share,
          'paid': paidBy == Household.second,
        },
      ];
    } else {
      // 50% for A and B, 50% for the 3 sisters
      double brothersShare = (totalAmount * 0.50) / 2;
      double sistersShare = (totalAmount * 0.50) / 3;

      return [
        {
          'name': Household.payer,
          'value': brothersShare,
          'paid': paidBy == Household.payer,
        },
        {
          'name': Household.second,
          'value': brothersShare,
          'paid': paidBy == Household.second,
        },
        {
          'name': Household.third,
          'value': sistersShare,
          'paid': paidBy == Household.third,
        },
        {
          'name': Household.fourth,
          'value': sistersShare,
          'paid': paidBy == Household.fourth,
        },
        {
          'name': Household.fifth,
          'value': sistersShare,
          'paid': paidBy == Household.fifth,
        },
      ];
    }
  }
}
