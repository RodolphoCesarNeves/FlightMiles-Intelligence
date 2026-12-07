import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import 'travel_data_source.dart';

/// Modo seguro: não inventa preços quando o backend real não foi configurado.
class UnavailableTravelDataSource implements TravelDataSource {
  @override
  Future<List<FlightOffer>> search(TravelSearch search) async {
    throw StateError(
        'Consulta de tarifas reais ainda não configurada. O aplicativo não exibirá preços fictícios. Configure o backend FlightMiles com um fornecedor autorizado para habilitar pesquisas reais.');
  }
}
