import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import 'travel_data_source.dart';

/// Cliente do backend. Credenciais dos fornecedores permanecem no servidor.
class BackendTravelDataSource implements TravelDataSource {
  BackendTravelDataSource({
    required this.baseUrl,
    http.Client? client,
    DateTime Function()? clock,
  })  : _client = client ?? http.Client(),
        _clock = clock ?? DateTime.now;

  final String baseUrl;
  final http.Client _client;
  final DateTime Function() _clock;

  Uri _endpoint(String path) {
    final base = Uri.tryParse(baseUrl);
    if (base == null ||
        !base.hasScheme ||
        base.host.isEmpty ||
        !{'https', 'http'}.contains(base.scheme)) {
      throw StateError('Endereço do serviço de pesquisa inválido.');
    }
    if (base.scheme != 'https' &&
        base.host != 'localhost' &&
        base.host != '10.0.2.2') {
      throw StateError('O serviço remoto precisa utilizar HTTPS.');
    }
    return base.replace(
      path: '${base.path.replaceFirst(RegExp(r'/$'), '')}$path',
      query: null,
      fragment: null,
    );
  }

  @override
  Future<List<FlightOffer>> search(TravelSearch search) async {
    final path = search.mode == SearchMode.package
        ? '/v1/search/packages'
        : '/v1/search/flights';
    final payload = <String, dynamic>{
      'origin': search.origin,
      'destination': search.destination,
      'tripType': search.tripType.name,
      'dateMode': search.dateMode.name,
      'departureDate': search.departure,
      'returnDate':
          search.tripType == TripType.roundTrip ? search.returnDate : null,
      'year': search.dateMode == DateMode.wholeYear ? search.year : null,
      'adults': search.adults,
      'children': search.children,
      'infants': search.infants,
      'airlines': search.airlines,
      'cabin': search.cabin,
      'currency': 'BRL',
    };
    late http.Response response;
    try {
      response = await _client
          .post(
            _endpoint(path),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      throw StateError(
        'Não foi possível consultar o serviço de tarifas. Verifique a conexão e tente novamente.',
      );
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw StateError(
        'O serviço recusou a autenticação. Verifique a configuração do backend.',
      );
    }
    if (response.statusCode == 429) {
      throw StateError(
        'Limite de consultas atingido. Aguarde antes de pesquisar novamente.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Serviço de tarifas indisponível (HTTP ${response.statusCode}).',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['offers'] is! List) {
      throw const FormatException(
        'Resposta do serviço fora do contrato esperado.',
      );
    }
    final source = decoded['source'];
    final fetchedAt = DateTime.tryParse('${decoded['fetchedAt'] ?? ''}');
    if (source is! String || source.trim().isEmpty || fetchedAt == null) {
      throw const FormatException(
        'Resposta sem fonte ou horário de consulta.',
      );
    }
    final offers = <FlightOffer>[];
    for (final item in decoded['offers'] as List) {
      if (item is Map<String, dynamic>) {
        final offer = _parseOffer(item, source, fetchedAt);
        if (offer != null) offers.add(offer);
      }
    }
    offers.sort((a, b) => a
        .cashTotalCents(search.payingPassengers)
        .compareTo(b.cashTotalCents(search.payingPassengers)));
    return offers;
  }

  Future<Map<String, dynamic>> revalidate(String offerId) async {
    if (!RegExp(r'^off_[A-Za-z0-9]+$').hasMatch(offerId)) {
      throw StateError('Identificador de oferta inválido para revalidação Duffel.');
    }
    return _postJson(
      _endpoint('/v1/offers/${Uri.encodeComponent(offerId)}/revalidate'),
      timeout: const Duration(seconds: 20),
    );
  }

  Future<Map<String, dynamic>> getBookingLinks(String offerId) async {
    if (!offerId.startsWith('ignav_')) {
      throw StateError('Esta oferta não utiliza o fluxo de links da Ignav.');
    }
    return _postJson(
      _endpoint('/v1/offers/${Uri.encodeComponent(offerId)}/booking-links'),
      timeout: const Duration(seconds: 20),
    );
  }

  Future<Map<String, dynamic>> _postJson(
    Uri uri, {
    required Duration timeout,
  }) async {
    final response = await _client
        .post(uri, headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        }).timeout(timeout);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Resposta do serviço inválida.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(decoded['error']?.toString() ??
          'Não foi possível concluir a operação no fornecedor.');
    }
    return decoded;
  }

  FlightOffer? _parseOffer(
    Map<String, dynamic> j,
    String source,
    DateTime fetchedAt,
  ) {
    if (j['isLive'] != true || j['currency'] != 'BRL') return null;
    final expiry = DateTime.tryParse('${j['expiresAt'] ?? ''}');
    if (expiry == null || !expiry.isAfter(_clock())) return null;

    final rawBookingUrl = j['bookingUrl'];
    final booking = rawBookingUrl is String && rawBookingUrl.isNotEmpty
        ? Uri.tryParse(rawBookingUrl)
        : null;
    if (booking != null &&
        (booking.scheme != 'https' || booking.host.isEmpty)) {
      return null;
    }

    final evidenceType = j['evidenceType'] as String? ?? 'LIVE_DISCOVERY';
    if (!{'LIVE_BOOKABLE', 'LIVE_DISCOVERY'}.contains(evidenceType)) {
      return null;
    }

    int? moneyCents(String key) {
      final value = j[key];
      if (value is num && value.isFinite && value >= 0) {
        return (value * 100).round();
      }
      if (value is String) {
        final parsed = num.tryParse(value);
        if (parsed != null && parsed.isFinite && parsed >= 0) {
          return (parsed * 100).round();
        }
      }
      return null;
    }

    int? integer(String key) {
      final value = j[key];
      return value is int && value >= 0 ? value : null;
    }

    final cashCents = moneyCents('cashPerPersonBrl');
    final taxesCents = moneyCents('taxesPerPersonBrl');
    final groupTotalCents = moneyCents('totalForGroupBrl');
    final cash = cashCents == null ? null : (cashCents / 100).round();
    final taxes = taxesCents == null ? null : (taxesCents / 100).round();
    final miles = integer('milesPerPerson');
    final stops = integer('stops');
    final id = j['id'];
    final airline = j['airline'];
    final origin = j['origin'];
    final destination = j['destination'];
    final departure = j['departure'];
    final arrival = j['arrival'];

    if (cash == null ||
        taxes == null ||
        miles == null ||
        stops == null ||
        id is! String ||
        airline is! String ||
        origin is! String ||
        destination is! String ||
        departure is! String ||
        arrival is! String) {
      return null;
    }

    if (evidenceType == 'LIVE_BOOKABLE' && booking == null) return null;

    return FlightOffer(
      id: id,
      airline: airline,
      flightNumber: j['flightNumber'] as String? ?? '',
      origin: origin,
      destination: destination,
      departure: departure,
      arrival: arrival,
      returnDeparture: j['returnDeparture'] as String? ?? departure,
      returnArrival: j['returnArrival'] as String? ?? arrival,
      stops: stops,
      cashPerPerson: cash,
      taxesPerPerson: taxes,
      cashPerPersonCents: cashCents,
      taxesPerPersonCents: taxesCents,
      groupTotalCents: groupTotalCents,
      taxesIncludedInTotal: j['taxesIncludedInTotal'] == true,
      milesPerPerson: miles,
      fixedMilesPerPerson: 0,
      fixedProgram: '',
      baggage:
          j['baggage'] as String? ?? 'Consulte as condições da companhia',
      bookingUrl: booking?.toString() ?? '',
      isPackage: j['isPackage'] == true,
      hotelName: j['hotelName'] as String? ?? '',
      hotelNights: integer('hotelNights') ?? 0,
      source: source,
      isLive: true,
      evidenceType: evidenceType,
      currency: 'BRL',
      fetchedAt: fetchedAt,
      expiresAt: expiry,
    );
  }
}
