import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import '../datasources/travel_data_source.dart';

class TravelRepository {
  TravelRepository(this.source);
  final TravelDataSource source;
  Future<List<FlightOffer>> search(TravelSearch search) =>
      source.search(search);
}
