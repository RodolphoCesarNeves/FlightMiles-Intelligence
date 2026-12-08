import 'package:flutter_test/flutter_test.dart';
import 'package:flightmiles_intelligence/domain/entities/travel_search.dart';

void main() {
  test('permite pesquisar com origem e destino vazio para explorar destinos', () {
    const search = TravelSearch(
      origin: 'JPA',
      destination: '',
      departure: '2027-03-10',
      returnDate: '2027-03-17',
    );
    expect(search.validationError(today: DateTime(2026, 12, 7)), isNull);
  });

  test('continua rejeitando destino igual à origem quando informado', () {
    const search = TravelSearch(
      origin: 'JPA',
      destination: 'JPA',
      departure: '2027-03-10',
      returnDate: '2027-03-17',
    );
    expect(search.validationError(today: DateTime(2026, 12, 7)),
        'Origem e destino precisam ser diferentes.');
  });

  test('permite destino específico válido', () {
    const search = TravelSearch(
      origin: 'JPA',
      destination: 'GRU',
      departure: '2027-03-10',
      returnDate: '2027-03-17',
    );
    expect(search.validationError(today: DateTime(2026, 12, 7)), isNull);
  });
}
