import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flightmiles_intelligence/data/datasources/backend_travel_data_source.dart';
import 'package:flightmiles_intelligence/domain/entities/travel_search.dart';

void main() {
  final now = DateTime.utc(2026, 12, 7, 12);
  Map<String, dynamic> offer(
          {bool live = true,
          String currency = 'BRL',
          String expiry = '2026-12-07T13:00:00Z',
          String? booking = 'https://airline.example/checkout',
          num cash = 500.0, num taxes = 80.0, num? groupTotal}) =>
      {
        'id': 'offer-1',
        'airline': 'LATAM',
        'flightNumber': 'LA3000',
        'origin': 'JPA',
        'destination': 'GRU',
        'departure': '2027-01-10',
        'arrival': '12:00',
        'stops': 0,
        'cashPerPersonBrl': cash,
        'taxesPerPersonBrl': taxes,
        'taxesIncludedInTotal': true,
        if (groupTotal != null) 'totalForGroupBrl': groupTotal,
        'milesPerPerson': 25000,
        'isLive': live,
        'currency': currency,
        'expiresAt': expiry,
        if (booking != null) 'bookingUrl': booking,
      };

  test('envia parâmetros e mapeia somente oferta real válida', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
          jsonEncode({
            'source': 'Duffel',
            'fetchedAt': now.toIso8601String(),
            'offers': [offer()]
          }),
          200);
    });
    final source = BackendTravelDataSource(
        baseUrl: 'https://api.example.com', client: client, clock: () => now);
    final result = await source.search(const TravelSearch(
        origin: 'JPA',
        destination: 'GRU',
        departure: '2027-01-10',
        tripType: TripType.oneWay,
        adults: 2));
    expect(captured.method, 'POST');
    expect(captured.url.path, '/v1/search/flights');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['adults'], 2);
    expect(body['returnDate'], isNull);
    expect(result, hasLength(1));
    expect(result.single.isLive, isTrue);
    expect(result.single.source, 'Duffel');
    expect(result.single.cashTotal(2), 1160);
    expect(result.single.cashTotalCents(2), 116000);
    expect(result.single.taxesIncludedInTotal, isTrue);
  });

  test('preserva centavos e ordena pelo valor exato do grupo', () async {
    final client = MockClient((_) async => http.Response(
        jsonEncode({
          'source': 'Duffel',
          'fetchedAt': now.toIso8601String(),
          'offers': [
            offer(cash: 500.75, taxes: 80.25)
              ..['id'] = 'offer-more-expensive',
            offer(cash: 500.25, taxes: 80.25)
              ..['id'] = 'offer-cheaper',
          ]
        }),
        200));
    final source = BackendTravelDataSource(
        baseUrl: 'https://api.example.com', client: client, clock: () => now);
    final result = await source.search(const TravelSearch(
        origin: 'JPA',
        destination: 'GRU',
        tripType: TripType.oneWay,
        adults: 2));
    expect(result, hasLength(2));
    expect(result.first.id, 'offer-cheaper');
    expect(result.first.exactCashPerPersonCents, 50025);
    expect(result.first.exactTaxesPerPersonCents, 8025);
    expect(result.first.cashTotalCents(2), 116100);
  });

  test('usa o total do grupo informado pelo fornecedor sem multiplicar novamente', () async {
    final client = MockClient((_) async => http.Response(
        jsonEncode({
          'source': 'Duffel',
          'fetchedAt': now.toIso8601String(),
          'offers': [offer(cash: 600.00, taxes: 0, groupTotal: 1234.56)]
        }),
        200));
    final source = BackendTravelDataSource(
        baseUrl: 'https://api.example.com', client: client, clock: () => now);
    final result = await source.search(const TravelSearch(
        origin: 'JPA', destination: 'GRU', tripType: TripType.oneWay, adults: 2));
    expect(result.single.cashTotalCents(2), 123456);
    expect(result.single.cashTotal(2), 1235);
  });

  test('descarta oferta simulada, expirada, moeda diferente ou link inseguro',
      () async {
    final client = MockClient((_) async => http.Response(
        jsonEncode({
          'source': 'Provider',
          'fetchedAt': now.toIso8601String(),
          'offers': [
            offer(live: false),
            offer(expiry: '2026-12-07T11:59:00Z'),
            offer(currency: 'USD'),
            offer(booking: 'http://unsafe.example/'),
          ]
        }),
        200));
    final source = BackendTravelDataSource(
        baseUrl: 'https://api.example.com', client: client, clock: () => now);
    expect(await source.search(const TravelSearch()), isEmpty);
  });

  test('rejeita resposta sem fonte e timestamp', () async {
    final client = MockClient((_) async => http.Response(
        jsonEncode({
          'offers': [offer()]
        }),
        200));
    final source = BackendTravelDataSource(
        baseUrl: 'https://api.example.com', client: client, clock: () => now);
    expect(source.search(const TravelSearch()), throwsFormatException);
  });

  test('rejeita backend remoto sem HTTPS', () async {
    final source = BackendTravelDataSource(baseUrl: 'http://api.example.com');
    expect(source.search(const TravelSearch()), throwsStateError);
  });

  test('trata rate limit sem mascarar como ausência de voos', () async {
    final client = MockClient((_) async => http.Response('{}', 429));
    final source = BackendTravelDataSource(
        baseUrl: 'https://api.example.com', client: client, clock: () => now);
    expect(source.search(const TravelSearch()), throwsStateError);
  });
}
