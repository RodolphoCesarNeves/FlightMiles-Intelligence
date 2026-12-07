enum SearchMode { flight, package }

enum TripType { roundTrip, oneWay }

enum DateMode { specific, wholeYear }

enum FareType { cash, miles, cashAndMiles, fixedTable }

class TravelSearch {
  const TravelSearch({
    this.mode = SearchMode.flight,
    this.tripType = TripType.roundTrip,
    this.dateMode = DateMode.specific,
    this.origin = 'JPA',
    this.destination = '',
    this.departure = '2027-03-10',
    this.returnDate = '2027-03-17',
    this.year = 2027,
    this.adults = 1,
    this.children = 0,
    this.infants = 0,
    this.airlines = const [],
    this.hasMiles = false,
    this.milesBalance = 0,
    this.program = 'LATAM Pass',
    this.transferBonus = 0,
    this.cabin = 'Econômica',
  });

  final SearchMode mode;
  final TripType tripType;
  final DateMode dateMode;
  final String origin, destination, departure, returnDate;
  final int year, adults, children, infants;
  final List<String> airlines;
  final bool hasMiles;
  final int milesBalance, transferBonus;
  final String program, cabin;
  int get payingPassengers => adults + children;
  int get totalPassengers => adults + children + infants;

  /// Returns a user-facing validation error, or null when this search is valid.
  /// [today] is injectable so date rules can be tested deterministically.
  String? validationError({DateTime? today}) {
    final currentDay = today ?? DateTime.now();
    final iataPattern = RegExp(r'^[A-Z]{3}$');
    if (!iataPattern.hasMatch(origin.trim().toUpperCase())) {
      return 'Informe a origem com um código IATA de 3 letras.';
    }
    if (destination.trim().isNotEmpty &&
        !iataPattern.hasMatch(destination.trim().toUpperCase())) {
      return 'Destino inválido. Escolha uma cidade ou aeroporto sugerido, ou deixe em branco para explorar.';
    }
    if (destination.trim().isNotEmpty && origin.trim().toUpperCase() == destination.trim().toUpperCase()) {
      return 'Origem e destino precisam ser diferentes.';
    }
    if (adults < 1 || children < 0 || infants < 0) {
      return 'Informe ao menos um adulto e quantidades válidas de passageiros.';
    }
    if (infants > adults) {
      return 'Cada bebê de colo precisa viajar acompanhado por um adulto.';
    }
    if (totalPassengers > 9) {
      return 'A busca permite até 9 passageiros por reserva.';
    }
    if (dateMode == DateMode.specific) {
      final outbound = DateTime.tryParse(departure);
      if (outbound == null ||
          outbound.toIso8601String().substring(0, 10) != departure) {
        return 'A data de ida é inválida.';
      }
      final startOfToday =
          DateTime(currentDay.year, currentDay.month, currentDay.day);
      if (outbound.isBefore(startOfToday)) {
        return 'A data de ida não pode estar no passado.';
      }
      if (tripType == TripType.roundTrip) {
        final inbound = DateTime.tryParse(returnDate);
        if (inbound == null ||
            inbound.toIso8601String().substring(0, 10) != returnDate) {
          return 'A data de volta é inválida.';
        }
        if (inbound.isBefore(outbound)) {
          return 'A volta não pode ser anterior à ida.';
        }
      }
    } else if (year < currentDay.year || year > currentDay.year + 6) {
      return 'Escolha um ano entre ${currentDay.year} e ${currentDay.year + 6}.';
    }
    return null;
  }

  TravelSearch copyWith(
          {SearchMode? mode,
          TripType? tripType,
          DateMode? dateMode,
          String? origin,
          String? destination,
          String? departure,
          String? returnDate,
          int? year,
          int? adults,
          int? children,
          int? infants,
          List<String>? airlines,
          bool? hasMiles,
          int? milesBalance,
          String? program,
          int? transferBonus,
          String? cabin}) =>
      TravelSearch(
          mode: mode ?? this.mode,
          tripType: tripType ?? this.tripType,
          dateMode: dateMode ?? this.dateMode,
          origin: origin ?? this.origin,
          destination: destination ?? this.destination,
          departure: departure ?? this.departure,
          returnDate: returnDate ?? this.returnDate,
          year: year ?? this.year,
          adults: adults ?? this.adults,
          children: children ?? this.children,
          infants: infants ?? this.infants,
          airlines: airlines ?? this.airlines,
          hasMiles: hasMiles ?? this.hasMiles,
          milesBalance: milesBalance ?? this.milesBalance,
          program: program ?? this.program,
          transferBonus: transferBonus ?? this.transferBonus,
          cabin: cabin ?? this.cabin);

  Map<String, dynamic> toJson() => {
        'mode': mode.name,
        'tripType': tripType.name,
        'dateMode': dateMode.name,
        'origin': origin,
        'destination': destination,
        'departure': departure,
        'returnDate': returnDate,
        'year': year,
        'adults': adults,
        'children': children,
        'infants': infants,
        'airlines': airlines,
        'hasMiles': hasMiles,
        'milesBalance': milesBalance,
        'program': program,
        'transferBonus': transferBonus,
        'cabin': cabin
      };

  factory TravelSearch.fromJson(Map<String, dynamic> j) => TravelSearch(
      mode: SearchMode.values.byName(j['mode'] ?? 'flight'),
      tripType: TripType.values.byName(j['tripType'] ?? 'roundTrip'),
      dateMode: DateMode.values.byName(j['dateMode'] ?? 'specific'),
      origin: j['origin'] ?? 'JPA',
      destination: j['destination'] ?? '',
      departure: j['departure'] ?? '2027-03-10',
      returnDate: j['returnDate'] ?? '2027-03-17',
      year: j['year'] ?? 2027,
      adults: j['adults'] ?? 1,
      children: j['children'] ?? 0,
      infants: j['infants'] ?? 0,
      airlines: List<String>.from(j['airlines'] ?? const <String>[]),
      hasMiles: j['hasMiles'] ?? false,
      milesBalance: j['milesBalance'] ?? 0,
      program: j['program'] ?? 'LATAM Pass',
      transferBonus: j['transferBonus'] ?? 0,
      cabin: j['cabin'] ?? 'Econômica');
}

class SavedSearch {
  const SavedSearch(
      {required this.name, required this.search, this.isDefault = false});
  final String name;
  final TravelSearch search;
  final bool isDefault;
  Map<String, dynamic> toJson() =>
      {'name': name, 'search': search.toJson(), 'isDefault': isDefault};
  factory SavedSearch.fromJson(Map<String, dynamic> j) => SavedSearch(
      name: j['name'],
      search: TravelSearch.fromJson(Map<String, dynamic>.from(j['search'])),
      isDefault: j['isDefault'] ?? false);
}
