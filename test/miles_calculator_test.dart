import 'package:flutter_test/flutter_test.dart';
import 'package:flightmiles_intelligence/domain/services/miles_calculator.dart';

void main() {
  test('aplica bônus de transferência', () {
    expect(MilesCalculator.applyTransferBonus(40000, 25), 50000);
  });

  test('limita milhas usadas ao saldo e preserva taxas', () {
    final q = MilesCalculator.calculate(
        cashTotal: 5000,
        milesPerPerson: 40000,
        fixedMilesPerPerson: 30000,
        passengers: 2,
        balance: 45000,
        taxesTotal: 200,
        centsPerMile: 1.8);
    expect(q.milesUsed, 45000);
    expect(q.balanceAfter, 0);
    expect(q.fixedMilesTotal, 60000);
    expect(q.milesCoverDynamic, isFalse);
    expect(q.cashPlusMilesCash, 4190);
  });

  test('saldo suficiente cobre resgate dinâmico e fixo quando aplicável', () {
    final q = MilesCalculator.calculate(
        cashTotal: 5200,
        milesPerPerson: 20000,
        fixedMilesPerPerson: 18000,
        passengers: 2,
        balance: 45000,
        taxesTotal: 200);
    expect(q.milesCoverDynamic, isTrue);
    expect(q.milesCoverFixed, isTrue);
    expect(q.fixedIsCheaper, isTrue);
  });

  test('rejeita entradas negativas, zero passageiros e taxas acima do preço',
      () {
    expect(
        () => MilesCalculator.calculate(
            cashTotal: -1,
            milesPerPerson: 1,
            fixedMilesPerPerson: 1,
            passengers: 1,
            balance: 1,
            taxesTotal: 0),
        throwsArgumentError);
    expect(
        () => MilesCalculator.calculate(
            cashTotal: 100,
            milesPerPerson: 1,
            fixedMilesPerPerson: 1,
            passengers: 0,
            balance: 1,
            taxesTotal: 0),
        throwsArgumentError);
    expect(
        () => MilesCalculator.calculate(
            cashTotal: 100,
            milesPerPerson: 1,
            fixedMilesPerPerson: 1,
            passengers: 1,
            balance: 1,
            taxesTotal: 101),
        throwsArgumentError);
  });

  test('converte centavos por milha para reais corretamente', () {
    final q = MilesCalculator.calculate(
        cashTotal: 1000,
        milesPerPerson: 10000,
        fixedMilesPerPerson: 0,
        passengers: 1,
        balance: 10000,
        taxesTotal: 100,
        centsPerMile: 2.0);
    expect(q.cashPlusMilesCash,
        800); // R$ 200 de abatimento: R$ 700 de tarifa + R$ 100 de taxas.
  });

  test('bônus não aceita valores negativos', () {
    expect(
        () => MilesCalculator.applyTransferBonus(-5, 20), throwsArgumentError);
  });
  test('calcula o custo efetivo por milheiro', () {
    final scenario = MilesCalculator.calculate(
      cashTotal: 1000,
      milesPerPerson: 10000,
      fixedMilesPerPerson: 0,
      passengers: 1,
      balance: 10000,
      taxesTotal: 100,
      centsPerMile: 2.0,
    );

    expect(scenario.effectiveCostPerThousand, 20.0);
  });

  test('custo por milheiro fica ausente quando nenhum ponto foi usado', () {
    final scenario = MilesCalculator.calculate(
      cashTotal: 1000,
      milesPerPerson: 10000,
      fixedMilesPerPerson: 0,
      passengers: 1,
      balance: 0,
      taxesTotal: 100,
    );

    expect(scenario.effectiveCostPerThousand, isNull);
  });
}


  test('não aplica abatimento acima da tarifa e preserva impostos', () {
    final scenario = MilesCalculator.calculate(
      cashTotal: 1000,
      milesPerPerson: 10000,
      fixedMilesPerPerson: 0,
      passengers: 1,
      balance: 10000,
      taxesTotal: 250,
      centsPerMile: 100,
    );

    expect(scenario.cashPlusMilesCash, 250);
    expect(scenario.milesUsed, 10000);
    expect(scenario.balanceAfter, 0);
  });

  test('bônus fracionário é arredondado para baixo em pontos inteiros', () {
    expect(MilesCalculator.applyTransferBonus(101, 25), 126);
  });

  test('rejeita custo por milha não finito ou negativo', () {
    for (final value in [-0.1, double.nan, double.infinity]) {
      expect(
        () => MilesCalculator.calculate(
          cashTotal: 1000,
          milesPerPerson: 10000,
          fixedMilesPerPerson: 0,
          passengers: 1,
          balance: 10000,
          taxesTotal: 100,
          centsPerMile: value,
        ),
        throwsArgumentError,
      );
    }
  });
