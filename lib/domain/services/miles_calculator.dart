class PaymentScenario {
  const PaymentScenario(
      {required this.cashTotal,
      required this.milesTotal,
      required this.cashPlusMilesCash,
      required this.milesUsed,
      required this.balanceAfter,
      required this.fixedMilesTotal,
      required this.fixedIsCheaper,
      required this.fixedCashTotal,
      required this.milesCoverDynamic,
      required this.milesCoverFixed,
      required this.effectiveCostPerThousand});
  final int cashTotal, milesTotal, cashPlusMilesCash, milesUsed, balanceAfter;
  final int fixedMilesTotal, fixedCashTotal;
  final double? effectiveCostPerThousand;
  final bool fixedIsCheaper, milesCoverDynamic, milesCoverFixed;
}

/// Comparação estimativa: centsPerMile representa centavos de real por milha.
/// Ex.: 1.8 equivale a R$ 0,018 por milha. Não reproduz produtos comerciais
/// nem confirma disponibilidade award.
class MilesCalculator {
  static PaymentScenario calculate(
      {required int cashTotal,
      required int milesPerPerson,
      required int fixedMilesPerPerson,
      required int passengers,
      required int balance,
      required int taxesTotal,
      double centsPerMile = 1.8}) {
    if ([
      cashTotal,
      milesPerPerson,
      fixedMilesPerPerson,
      passengers,
      balance,
      taxesTotal
    ].any((v) => v < 0)) {
      throw ArgumentError(
          'Valores monetários, milhas, passageiros e saldo não podem ser negativos.');
    }
    if (passengers == 0) {
      throw ArgumentError('Informe ao menos um passageiro pagante.');
    }
    if (taxesTotal > cashTotal) {
      throw ArgumentError('As taxas não podem superar o total em dinheiro.');
    }
    if (!centsPerMile.isFinite || centsPerMile < 0) {
      throw ArgumentError.value(centsPerMile, 'centsPerMile');
    }
    final needed = milesPerPerson * passengers;
    final fixed = fixedMilesPerPerson * passengers;
    final usable = balance < needed ? balance : needed;
    final fareCash = cashTotal - taxesTotal;
    final offset = ((usable * centsPerMile) / 100).round().clamp(0, fareCash);
    return PaymentScenario(
        cashTotal: cashTotal,
        milesTotal: needed,
        cashPlusMilesCash: taxesTotal + fareCash - offset,
        milesUsed: usable,
        balanceAfter: balance - usable,
        fixedMilesTotal: fixed,
        fixedIsCheaper: fixed > 0 && (needed == 0 || fixed < needed),
        fixedCashTotal: taxesTotal,
        milesCoverDynamic: needed > 0 && balance >= needed,
        milesCoverFixed: fixed > 0 && balance >= fixed,
        effectiveCostPerThousand: usable == 0 ? null : offset * 1000 / usable);
  }

  static int applyTransferBonus(int points, int bonusPercent) {
    if (points < 0 || bonusPercent < 0) {
      throw ArgumentError('Pontos e bônus não podem ser negativos.');
    }
    return (points * (100 + bonusPercent) / 100).floor();
  }
}
