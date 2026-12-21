import 'package:app_herdeiros/models/household.dart';
import 'distribution.dart';

//import 'package:cloud_firestore/cloud_firestore.dart';

class WaterBill {
  final String? id;
  final double amount;
  final DateTime date;
  final String? imageUrl;
  final List<Map<String, dynamic>> distributions;
  final String paidBy;
  final bool isTenantPaying;

  WaterBill({
    this.id,
    required this.amount,
    required this.date,
    this.imageUrl,
    required this.distributions,
    String? paidBy,
    this.isTenantPaying = true,
  }) : paidBy = paidBy ?? Household.payer;

  factory WaterBill.fromMap(Map<String, dynamic> data) {
    return WaterBill(
      id: data['id'],
      amount: (data['amount'] ?? 0).toDouble(),
      date: DateTime.parse(data['date']),
      imageUrl: data['image_url'],
      distributions: parseDistributions(data['distributions']),
      paidBy: data['paid_by'] ?? Household.payer,
      isTenantPaying: data['is_tenant_paying'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'amount': amount,
      'date': date.toIso8601String(),
      'image_url': imageUrl,
      'distributions': distributions,
      'paid_by': paidBy,
      'is_tenant_paying': isTenantPaying,
    };
  }

  /// Distribui o valor em 5 cotas iguais conforme a estrutura de herança:
  /// - 1 cota: A
  /// - 1 cota: B
  /// - 1 cota: dividida entre C, D, E (1/3 cada)
  /// - 1 cota: Casa Fora 1 (morador externo)
  /// - 1 cota: Casa Fora 2 (morador externo)
  /// Se [isTenantPaying] for true, uma das cotas (Casa Fora 1) já nasce como PAGA.
  static List<Map<String, dynamic>> calculateDistributions(
    double totalAmount, {
    bool isTenantPaying = true,
    String? paidBy,
  }) {
    paidBy ??= Household.payer;
    final double cotaUnitaria = totalAmount / 5;
    final double tercoUmaCota = cotaUnitaria / 3;

    return [
      {
        'name': Household.payer,
        'value': cotaUnitaria,
        'paid': paidBy == Household.payer ? true : false,
      },
      {
        'name': Household.second,
        'value': cotaUnitaria,
        'paid': paidBy == Household.second ? true : false,
      },
      {'name': Household.third, 'value': tercoUmaCota, 'paid': false},
      {'name': Household.fourth, 'value': tercoUmaCota, 'paid': false},
      {'name': Household.fifth, 'value': tercoUmaCota, 'paid': false},
      {
        'name': Household.house,
        'value': cotaUnitaria,
        'paid': false, // Esta é outra casa, A como herdeiro é a primeira cota
      },
      {
        'name': 'Casa Loja',
        'value': cotaUnitaria,
        'paid': isTenantPaying, // Se o inquilino paga, já nasce como PAGA
      },
    ];
  }

  /// Retorna apenas os cinco herdeiros com suas cotas conforme o sistema:
  /// - A, B: 1 cota cada (cotaUnitaria)
  /// - C, D, E: 1/3 de uma cota cada
  static Map<String, double> heirShares(double totalAmount) {
    final double cotaUnitaria = totalAmount / 5;
    final double tercoUmaCota = cotaUnitaria / 3;

    return {
      Household.payer: cotaUnitaria,
      Household.second: cotaUnitaria,
      Household.third: tercoUmaCota,
      Household.fourth: tercoUmaCota,
      Household.fifth: tercoUmaCota,
    };
  }
}
