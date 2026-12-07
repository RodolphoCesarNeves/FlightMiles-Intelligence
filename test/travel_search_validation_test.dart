import 'package:flutter_test/flutter_test.dart';
import 'package:flightmiles_intelligence/domain/entities/travel_search.dart';

void main() {
  final today = DateTime(2026, 12, 6);

  test('accepts a valid one-way search with infants accompanied by adults', () {
    const search = TravelSearch(
      tripType: TripType.oneWay,
      origin: 'JPA',
      destination: 'LIS',
      departure: '2027-03-10',
      adults: 1,
      infants: 1,
    );

    expect(search.validationError(today: today), isNull);
  });

  test('rejects invalid and identical airport codes', () {
    expect(
      const TravelSearch(origin: 'JP', destination: 'LIS')
          .validationError(today: today),
      contains('IATA'),
    );
    expect(
      const TravelSearch(origin: 'GRU', destination: 'GRU')
          .validationError(today: today),
      contains('diferentes'),
    );
  });

  test('rejects return before departure and past outbound dates', () {
    expect(
      const TravelSearch(departure: '2027-03-10', returnDate: '2027-03-09')
          .validationError(today: today),
      contains('anterior'),
    );
    expect(
      const TravelSearch(departure: '2026-12-05').validationError(today: today),
      contains('passado'),
    );
  });

  test('rejects impossible calendar dates instead of normalizing them', () {
    expect(
      const TravelSearch(departure: '2027-02-30').validationError(today: today),
      contains('inválida'),
    );
  });

  test('enforces infant accompaniment and a maximum of nine travelers', () {
    expect(
      const TravelSearch(adults: 1, infants: 2).validationError(today: today),
      contains('adulto'),
    );
    expect(
      const TravelSearch(adults: 9, children: 1).validationError(today: today),
      contains('9 passageiros'),
    );
  });
}
