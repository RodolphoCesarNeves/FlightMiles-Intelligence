import 'package:flutter_test/flutter_test.dart';
import 'package:flightmiles_intelligence/domain/entities/travel_search.dart';

void main() {
  test('round-trips all search preferences through JSON', () {
    const original = TravelSearch(
      mode: SearchMode.package,
      tripType: TripType.oneWay,
      dateMode: DateMode.wholeYear,
      origin: 'JPA',
      destination: 'LIS',
      year: 2027,
      adults: 2,
      children: 1,
      infants: 1,
      airlines: ['LATAM', 'TAP Air Portugal'],
      hasMiles: true,
      milesBalance: 85000,
      program: 'LATAM Pass',
      transferBonus: 30,
      cabin: 'Executiva',
    );

    final restored = TravelSearch.fromJson(original.toJson());

    expect(restored.toJson(), original.toJson());
    expect(restored.totalPassengers, 4);
    expect(restored.payingPassengers, 3);
  });

  test('round-trips saved search name, criteria and default flag', () {
    const saved = SavedSearch(
      name: 'Férias em Lisboa',
      isDefault: true,
      search: TravelSearch(
        origin: 'JPA',
        destination: 'LIS',
        departure: '2027-06-01',
        returnDate: '2027-06-15',
        adults: 2,
        airlines: ['TAP Air Portugal'],
      ),
    );

    final restored = SavedSearch.fromJson(saved.toJson());

    expect(restored.name, 'Férias em Lisboa');
    expect(restored.isDefault, isTrue);
    expect(restored.search.toJson(), saved.search.toJson());
  });

  test('uses backward-compatible defaults for older saved searches', () {
    final restored = TravelSearch.fromJson({
      'origin': 'GRU',
      'destination': 'LIS',
    });

    expect(restored.mode, SearchMode.flight);
    expect(restored.tripType, TripType.roundTrip);
    expect(restored.dateMode, DateMode.specific);
    expect(restored.adults, 1);
    expect(restored.children, 0);
    expect(restored.infants, 0);
    expect(restored.airlines, isEmpty);
    expect(restored.hasMiles, isFalse);
  });
}
