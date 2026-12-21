import 'package:app_herdeiros/models/household.dart';
import 'distribution.dart';

class IPTURecord {
  final String? id;
  final String description; // Ex: IPTU 2024
  final double amount;
  final DateTime date;
  final String iptuType; // 'fundos' or 'frente'
  final List<Map<String, dynamic>> distributions;
  final List<String> images;
  final String paidBy;

  IPTURecord({
    this.id,
    required this.description,
    required this.amount,
    required this.date,
    required this.iptuType,
    required this.distributions,
    this.images = const [],
    String? paidBy,
  }) : paidBy = paidBy ?? Household.payer;

  factory IPTURecord.fromMap(Map<String, dynamic> data) {
    return IPTURecord(
      id: data['id'],
      description: data['description'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      date: DateTime.parse(data['date'] as String),
      iptuType: data['iptu_type'] ?? 'frente',
      distributions: parseDistributions(data['distributions']),
      images: List<String>.from(data['images'] ?? []),
      paidBy: data['paid_by'] ?? Household.payer,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'description': description,
      'amount': amount,
      'date': date.toIso8601String(),
      'iptu_type': iptuType,
      'distributions': distributions,
      'images': images,
      'paid_by': paidBy,
    };
  }

  static List<Map<String, dynamic>> calculateDistributions(
    double totalAmount,
    String type, {
    List<String>? paidNames,
  }) {
    final paid = paidNames ?? [Household.payer];
    if (type == 'fundos') {
      double half = totalAmount / 2;
      return [
        {
          'name': Household.payer,
          'value': half,
          'paid': paid.contains(Household.payer),
        },
        {
          'name': Household.second,
          'value': half,
          'paid': paid.contains(Household.second),
        },
      ];
    } else {
      // 5 heirs
      double share = totalAmount / 5;
      final heirs = [
        Household.payer,
        Household.second,
        Household.third,
        Household.fourth,
        Household.fifth,
      ];
      return heirs.map((name) {
        return {'name': name, 'value': share, 'paid': paid.contains(name)};
      }).toList();
    }
  }
}
