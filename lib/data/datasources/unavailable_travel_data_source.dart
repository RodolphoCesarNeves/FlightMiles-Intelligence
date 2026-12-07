import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import 'travel_data_source.dart';

/// Modo seguro: não inventa preços quando o backend real não foi configurado.
class UnavailableTravelDataSource implements TravelDataSource {
  @override
  Future<List<FlightOffer>> search(TravelSearch search) async {
    throw StateError(
        'A busca online de tarifas está temporariamente indisponível. Nenhum preço fictício será exibido. Tente novamente mais tarde.');
  }
}
