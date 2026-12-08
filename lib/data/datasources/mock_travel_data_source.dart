import 'dart:math';
import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import '../../domain/services/fixed_award_engine.dart';
import 'travel_data_source.dart';

class MockTravelDataSource implements TravelDataSource {
  static const airlines = [
    'LATAM',
    'GOL',
    'Azul',
    'Iberia',
    'TAP Air Portugal',
    'Air France',
    'KLM',
    'American Airlines',
    'United',
    'Copa Airlines',
    'Lufthansa',
    'British Airways',
    'Qatar Airways',
    'Emirates'
  ];
  static const _codes = [
    'LA',
    'G3',
    'AD',
    'IB',
    'TP',
    'AF',
    'KL',
    'AA',
    'UA',
    'CM',
    'LH',
    'BA',
    'QR',
    'EK'
  ];
  @override
  Future<List<FlightOffer>> search(TravelSearch s) async {
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (s.origin == s.destination) {
      throw ArgumentError('Origem e destino precisam ser diferentes.');
    }
    final seed = s.origin.hashCode ^ s.destination.hashCode ^ s.year;
    final random = Random(seed);
    final count = s.dateMode == DateMode.wholeYear ? 30 : 18;
    final award = FixedAwardEngine().quote(s.origin, s.destination, s.cabin);
    final out = <FlightOffer>[];
    for (var i = 0; i < count; i++) {
      final idx = i % airlines.length;
      final airline = airlines[idx];
      if (s.airlines.isNotEmpty &&
          !s.airlines.contains('Todas') &&
          !s.airlines.contains(airline)) {
        continue;
      }
      final date = s.dateMode == DateMode.wholeYear
          ? DateTime(s.year, 1, 1).add(Duration(
              days: (i * 11 + random.nextInt(9)) %
                  (DateTime(s.year + 1, 1, 1)
                      .difference(DateTime(s.year, 1, 1))
                      .inDays)))
          : DateTime.parse(s.departure);
      final returnDate = s.tripType == TripType.oneWay
          ? date
          : (s.dateMode == DateMode.wholeYear
              ? date.add(Duration(days: 5 + (i % 12)))
              : DateTime.parse(s.returnDate));
      final base = 650 + random.nextInt(2600) + (i * 37);
      final cash = base - (i % 4 * 25);
      final pkg = s.mode == SearchMode.package;
      out.add(FlightOffer(
          id: 'MOCK-$seed-$i',
          airline: airline,
          flightNumber: '${_codes[idx]}${100 + random.nextInt(890)}',
          origin: s.origin,
          destination: s.destination,
          departure: date.toIso8601String().substring(0, 10),
          arrival: '14:${(10 + i * 3) % 60}'.padLeft(5, '0'),
          returnDeparture: returnDate.toIso8601String().substring(0, 10),
          returnArrival: '19:${(20 + i * 2) % 60}'.padLeft(5, '0'),
          stops: i % 3 == 0 ? 0 : i % 3,
          cashPerPerson: pkg ? cash + 900 : cash,
          taxesPerPerson: 95 + random.nextInt(180),
          milesPerPerson: 18000 + random.nextInt(68000),
          fixedMilesPerPerson: award.eligible ? award.miles : 0,
          fixedProgram: award.eligible ? award.program : '',
          baggage:
              i.isEven ? '1 bagagem de mão + 1 despachada' : '1 bagagem de mão',
          bookingUrl: 'https://www.google.com/travel/flights',
          isPackage: pkg,
          hotelName: pkg
              ? ['Hotel Central', 'Pousada Horizonte', 'Stay Executive'][i % 3]
              : '',
          hotelNights: pkg ? 7 : 0));
    }
    out.sort((a, b) => a
        .cashTotal(s.payingPassengers)
        .compareTo(b.cashTotal(s.payingPassengers)));
    // Busca anual sempre devolve exatamente 30 itens quando o filtro é Todas as Datas do Ano.
    if (s.dateMode == DateMode.wholeYear && out.length < 30) {
      final extra = await _fillAnnual(s, out.length, seed);
      out.addAll(extra);
      out.sort((a, b) => a
          .cashTotal(s.payingPassengers)
          .compareTo(b.cashTotal(s.payingPassengers)));
    }
    return s.dateMode == DateMode.wholeYear ? out.take(30).toList() : out;
  }

  Future<List<FlightOffer>> _fillAnnual(
      TravelSearch s, int start, int seed) async {
    final r = Random(seed + 91);
    final items = <FlightOffer>[];
    final eligibleAirlines = s.airlines.isEmpty || s.airlines.contains('Todas')
        ? airlines
        : airlines.where(s.airlines.contains).toList();
    if (eligibleAirlines.isEmpty) return items;
    final award = FixedAwardEngine().quote(s.origin, s.destination, s.cabin);
    for (var i = start; i < 30; i++) {
      final d = DateTime(s.year, 1, 1).add(Duration(
          days: (i * 13) %
              (DateTime(s.year + 1, 1, 1)
                  .difference(DateTime(s.year, 1, 1))
                  .inDays)));
      final c = 800 + r.nextInt(2400);
      items.add(FlightOffer(
          id: 'MOCK-ANNUAL-$i',
          airline: eligibleAirlines[i % eligibleAirlines.length],
          flightNumber: 'FM${200 + i}',
          origin: s.origin,
          destination: s.destination,
          departure: d.toIso8601String().substring(0, 10),
          arrival: '13:30',
          returnDeparture:
              d.add(const Duration(days: 8)).toIso8601String().substring(0, 10),
          returnArrival: '18:45',
          stops: i % 2,
          cashPerPerson: c,
          taxesPerPerson: 130,
          milesPerPerson: 30000 + r.nextInt(40000),
          fixedMilesPerPerson: award.eligible ? award.miles : 0,
          fixedProgram: award.eligible ? award.program : '',
          baggage: '1 bagagem de mão',
          bookingUrl: 'https://www.google.com/travel/flights',
          isPackage: s.mode == SearchMode.package,
          hotelName: s.mode == SearchMode.package ? 'Hotel demonstração' : '',
          hotelNights: s.mode == SearchMode.package ? 8 : 0));
    }
    return items;
  }
}
