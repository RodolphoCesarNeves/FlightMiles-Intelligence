import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/travel_search.dart';

class LocalStore {
  static const _savedKey = 'saved_searches_v1';
  static const _historyKey = 'search_history_v1';
  Future<List<SavedSearch>> loadSaved() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_savedKey);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => SavedSearch.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSearch(SavedSearch item) async {
    final p = await SharedPreferences.getInstance();
    final all = await loadSaved();
    final next = all.where((e) => e.name != item.name).toList();
    if (item.isDefault) {
      for (var i = 0; i < next.length; i++) {
        next[i] = SavedSearch(
            name: next[i].name, search: next[i].search, isDefault: false);
      }
    }
    next.add(item);
    await p.setString(
        _savedKey, jsonEncode(next.map((e) => e.toJson()).toList()));
  }

  Future<void> deleteSearch(String name) async {
    final p = await SharedPreferences.getInstance();
    final all = await loadSaved();
    await p.setString(
        _savedKey,
        jsonEncode(
            all.where((e) => e.name != name).map((e) => e.toJson()).toList()));
  }

  Future<TravelSearch?> loadDefault() async {
    final all = await loadSaved();
    for (final s in all) {
      if (s.isDefault) return s.search;
    }
    return null;
  }

  Future<void> addHistory(TravelSearch search) async {
    final p = await SharedPreferences.getInstance();
    final old = p.getStringList(_historyKey) ?? [];
    old.insert(0, jsonEncode(search.toJson()));
    if (old.length > 20) old.removeRange(20, old.length);
    await p.setStringList(_historyKey, old);
  }
}
