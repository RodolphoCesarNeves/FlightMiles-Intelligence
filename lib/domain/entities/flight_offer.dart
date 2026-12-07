class FlightOffer {
  const FlightOffer({
    required this.id,
    required this.airline,
    required this.flightNumber,
    required this.origin,
    required this.destination,
    required this.departure,
    required this.arrival,
    required this.returnDeparture,
    required this.returnArrival,
    required this.stops,
    required this.cashPerPerson,
    required this.taxesPerPerson,
    required this.milesPerPerson,
    required this.fixedMilesPerPerson,
    required this.fixedProgram,
    required this.baggage,
    required this.bookingUrl,
    required this.isPackage,
    required this.hotelName,
    required this.hotelNights,
    this.source = 'Fonte não informada',
    this.isLive = false,
    this.currency = 'BRL',
    this.fetchedAt,
    this.expiresAt,
  });
  final String id,
      airline,
      flightNumber,
      origin,
      destination,
      departure,
      arrival,
      returnDeparture,
      returnArrival;
  final int stops,
      cashPerPerson,
      taxesPerPerson,
      milesPerPerson,
      fixedMilesPerPerson,
      hotelNights;
  final String fixedProgram, baggage, bookingUrl, hotelName, source;
  final bool isPackage;

  /// true somente quando uma fonte remota confirmou que a oferta veio de inventário real.
  final bool isLive;
  final String currency;
  final DateTime? fetchedAt, expiresAt;
  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now());
  int cashTotal(int pax) => cashPerPerson * pax + taxesPerPerson * pax;
  int milesTotal(int pax) => milesPerPerson * pax;
  int fixedTotal(int pax) => fixedMilesPerPerson * pax;
}
