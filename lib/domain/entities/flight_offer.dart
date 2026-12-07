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
    this.cashPerPersonCents,
    this.taxesPerPersonCents,
    this.groupTotalCents,
    this.taxesIncludedInTotal = false,
    this.source = 'Fonte não informada',
    this.isLive = false,
    this.evidenceType = 'UNKNOWN',
    this.currency = 'BRL',
    this.fetchedAt,
    this.expiresAt,
  });
  final String id, airline, flightNumber, origin, destination, departure,
      arrival, returnDeparture, returnArrival;
  /// Campos legados em reais inteiros, mantidos para compatibilidade.
  final int stops, cashPerPerson, taxesPerPerson, milesPerPerson,
      fixedMilesPerPerson, hotelNights;
  /// Valores exatos em centavos; quando nulos, derivam dos campos legados.
  final int? cashPerPersonCents, taxesPerPersonCents, groupTotalCents;
  final bool taxesIncludedInTotal;
  final String fixedProgram, baggage, bookingUrl, hotelName, source;
  final bool isPackage, isLive;
  /// Nível de evidência: LIVE_BOOKABLE, LIVE_DISCOVERY, RULE_ONLY ou UNKNOWN.
  final String evidenceType;
  final String currency;
  final DateTime? fetchedAt, expiresAt;
  int get exactCashPerPersonCents => cashPerPersonCents ?? cashPerPerson * 100;
  int get exactTaxesPerPersonCents => taxesPerPersonCents ?? taxesPerPerson * 100;
  int cashTotal(int pax) => (cashTotalCents(pax) / 100).round();
  int cashTotalCents(int pax) => groupTotalCents ??
      (exactCashPerPersonCents + exactTaxesPerPersonCents) * pax;
  int milesTotal(int pax) => milesPerPerson * pax;
  int fixedTotal(int pax) => fixedMilesPerPerson * pax;
  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now());
}
