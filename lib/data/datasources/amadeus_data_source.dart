import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import 'travel_data_source.dart';

/// Adaptador de integração Amadeus Self-Service. Requer credenciais e mapeamento do contrato da conta.
/// O app usa MockTravelDataSource até que as credenciais sejam fornecidas por --dart-define.
class AmadeusDataSource implements TravelDataSource {
  AmadeusDataSource(
      {required this.clientId, required this.clientSecret, http.Client? client})
      : _client = client ?? http.Client();
  final String clientId, clientSecret;
  final http.Client _client;
  static const _base = 'https://test.api.amadeus.com';
  @override
  Future<List<FlightOffer>> search(TravelSearch search) async {
    if (clientId.isEmpty || clientSecret.isEmpty) {
      throw StateError('Credenciais Amadeus não configuradas.');
    }
    final tokenResponse = await _client
        .post(Uri.parse('$_base/v1/security/oauth2/token'), headers: {
      'Content-Type': 'application/x-www-form-urlencoded'
    }, body: {
      'grant_type': 'client_credentials',
      'client_id': clientId,
      'client_secret': clientSecret
    });
    if (tokenResponse.statusCode != 200) {
      throw StateError(
          'Falha na autenticação Amadeus: HTTP ${tokenResponse.statusCode}');
    }
    final token = (jsonDecode(tokenResponse.body)
        as Map<String, dynamic>)['access_token'] as String;
    final uri =
        Uri.parse('$_base/v2/shopping/flight-offers').replace(queryParameters: {
      'originLocationCode': search.origin,
      'destinationLocationCode': search.destination,
      'departureDate': search.departure,
      'adults': '${search.adults}',
      'currencyCode': 'BRL',
      'max': '50'
    });
    final response =
        await _client.get(uri, headers: {'Authorization': 'Bearer $token'});
    if (response.statusCode != 200) {
      throw StateError('Falha na busca Amadeus: HTTP ${response.statusCode}');
    }
    // O parser de ofertas reais deve respeitar regras tarifárias, moeda, taxas e itinerários do contrato habilitado.
    // Não convertemos payload parcial em oferta válida: mantém fallback seguro para o motor de demonstração.
    throw FormatException(
        'Resposta Amadeus recebida (${response.body.length} bytes), mas o mapeamento de emissão/retorno precisa ser homologado para a conta e produto contratados.');
  }
}
