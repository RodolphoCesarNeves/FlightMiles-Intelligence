import 'package:flutter_test/flutter_test.dart';
import 'package:flightmiles_intelligence/data/datasources/mock_travel_data_source.dart';
import 'package:flightmiles_intelligence/domain/entities/travel_search.dart';
import 'package:flightmiles_intelligence/domain/services/fixed_award_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('busca anual retorna exatamente 30 opções ordenadas', () async {
    final results = await MockTravelDataSource().search(const TravelSearch(
        origin: 'GRU',
        destination: 'LIS',
        year: 2027,
        dateMode: DateMode.wholeYear));
    expect(results.length, 30);
    final totals = results.map((e) => e.cashTotal(1)).toList();
    expect(totals, [...totals]..sort());
    expect(results.every((e) => e.departure.startsWith('2027-')), isTrue);
  });
  test('busca anual mantém 30 resultados com filtro de companhia', () async {
    final results = await MockTravelDataSource().search(const TravelSearch(
        origin: 'JPA',
        destination: 'LIS',
        year: 2027,
        dateMode: DateMode.wholeYear,
        airlines: ['LATAM']));
    expect(results.length, 30);
    expect(results.every((e) => e.airline == 'LATAM'), isTrue);
  });

  test('rota internacional sem distância cadastrada não inventa faixa fixa',
      () {
    final quote = FixedAwardEngine().quote('JPA', 'LHR', 'Econômica');
    expect(quote.eligible, isFalse);
    expect(quote.miles, 0);
    expect(quote.explanation, contains('Não há distância cadastrada'));
  });

  test('tabela de referência reconhece rota internacional', () {
    final quote = FixedAwardEngine().quote('GRU', 'LIS', 'Econômica');
    expect(quote.eligible, isTrue);
    expect(quote.miles, greaterThan(0));
  });

  test('estimativa da rota conhecida é simétrica nos dois sentidos', () {
    final engine = FixedAwardEngine();
    final outbound = engine.quote('GRU', 'LIS', 'Econômica');
    final inbound = engine.quote('LIS', 'GRU', 'Econômica');

    expect(inbound.eligible, isTrue);
    expect(inbound.miles, outbound.miles);
  });

  test('classe executiva aplica multiplicador sobre a mesma faixa', () {
    final engine = FixedAwardEngine();
    final economy = engine.quote('GRU', 'LIS', 'Econômica');
    final business = engine.quote('GRU', 'LIS', 'Executiva');

    expect(business.eligible, isTrue);
    expect(business.miles, (economy.miles * 2.15).round());
  });

  test('rota doméstica não recebe estimativa internacional', () {
    final quote = FixedAwardEngine().quote('JPA', 'REC', 'Econômica');

    expect(quote.eligible, isFalse);
    expect(quote.miles, 0);
    expect(quote.program, 'Não aplicável');
  });

  test('aeroporto fora do catálogo não recebe estimativa inventada', () {
    final quote = FixedAwardEngine().quote('GRU', 'XXX', 'Econômica');

    expect(quote.eligible, isFalse);
    expect(quote.miles, 0);
  });

  test('ida simples não gera retorno e pacote inclui hospedagem', () async {
    final flight = await MockTravelDataSource().search(
      const TravelSearch(tripType: TripType.oneWay),
    );
    expect(flight, isNotEmpty);
    expect(flight.every((offer) => offer.returnDeparture == offer.departure),
        isTrue);

    final packages = await MockTravelDataSource().search(
      const TravelSearch(mode: SearchMode.package, tripType: TripType.oneWay),
    );
    expect(packages.every((offer) => offer.isPackage), isTrue);
    expect(packages.every((offer) => offer.hotelName.isNotEmpty), isTrue);
    expect(packages.every((offer) => offer.hotelNights > 0), isTrue);
  });
}
