import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';

abstract interface class TravelDataSource {
  Future<List<FlightOffer>> search(TravelSearch search);
}
