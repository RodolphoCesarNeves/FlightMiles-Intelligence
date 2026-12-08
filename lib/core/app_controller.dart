import 'package:material_ui/material_ui.dart';
import '../data/datasources/backend_travel_data_source.dart';
import '../data/datasources/local_store.dart';
import '../data/datasources/mock_travel_data_source.dart';
import '../data/datasources/unavailable_travel_data_source.dart';
import '../data/repositories/travel_repository.dart';
import '../domain/entities/flight_offer.dart';
import '../domain/entities/travel_search.dart';

class AppController extends ChangeNotifier {
  AppController({LocalStore? store}) : store = store ?? LocalStore() {
    const endpoint = String.fromEnvironment('FLIGHTMILES_API_BASE_URL');
    const demoMode = bool.fromEnvironment('FLIGHTMILES_DEMO_MODE');
    if (demoMode) {
      repository = TravelRepository(MockTravelDataSource());
      dataMode = 'Demonstração — dados fictícios';
    } else if (endpoint.isNotEmpty) {
      repository = TravelRepository(BackendTravelDataSource(baseUrl: endpoint));
      dataMode = 'Consulta via backend';
    } else {
      repository = TravelRepository(UnavailableTravelDataSource());
      dataMode = 'Busca online indisponível';
    }
  }

  final LocalStore store;
  late final TravelRepository repository;
  late final String dataMode;
  TravelSearch search = const TravelSearch();
  List<FlightOffer> offers = [];
  List<SavedSearch> saved = [];
  bool loading = false, darkMode = false;
  String? error;

  Future<void> initialize() async {
    saved = await store.loadSaved();
    search = await store.loadDefault() ?? search;
    notifyListeners();
  }

  void update(TravelSearch value) {
    search = value;
    notifyListeners();
  }

  void toggleTheme() {
    darkMode = !darkMode;
    notifyListeners();
  }

  Future<void> runSearch() async {
    final validation = search.validationError();
    if (validation != null) {
      error = validation;
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    offers = [];
    notifyListeners();
    try {
      offers = await repository.search(search);
      await store.addHistory(search);
    } catch (e) {
      error = e.toString().replaceFirst('Bad state: ', '');
      offers = [];
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> revalidateOffer(String offerId) async {
    final source = repository.source;
    if (source is! BackendTravelDataSource) {
      throw StateError('Revalidação exige conexão com o backend real.');
    }
    return source.revalidate(offerId);
  }

  Future<Map<String, dynamic>> getBookingLinks(String offerId) async {
    final source = repository.source;
    if (source is! BackendTravelDataSource) {
      throw StateError('Links de compra exigem conexão com o backend real.');
    }
    return source.getBookingLinks(offerId);
  }

  Future<void> save(String name, bool isDefault) async {
    await store.saveSearch(
        SavedSearch(name: name, search: search, isDefault: isDefault));
    saved = await store.loadSaved();
    notifyListeners();
  }

  Future<void> delete(String name) async {
    await store.deleteSearch(name);
    saved = await store.loadSaved();
    notifyListeners();
  }

  void load(SavedSearch s) {
    search = s.search;
    notifyListeners();
  }
}
