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
    this.destination = 'GRU',
    this.departure = '2027-03-10',
    this.returnDate = '2027-03-17',
    this.year = 2027,
    this.adults = 1,
    this.children = 0,
    this.infants = 0,
    this.airlines = const ['Todas'],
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
      destination: j['destination'] ?? 'GRU',
      departure: j['departure'] ?? '2027-03-10',
      returnDate: j['returnDate'] ?? '2027-03-17',
      year: j['year'] ?? 2027,
      adults: j['adults'] ?? 1,
      children: j['children'] ?? 0,
      infants: j['infants'] ?? 0,
      airlines: List<String>.from(j['airlines'] ?? ['Todas']),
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
