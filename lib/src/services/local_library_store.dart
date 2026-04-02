import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tracked_item.dart';

class LocalLibraryStore {
  static const _libraryKey = 'movie_tracker_library_v1';

  Future<List<TrackedItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final encodedItems = prefs.getString(_libraryKey);

    if (encodedItems == null || encodedItems.isEmpty) {
      return <TrackedItem>[];
    }

    try {
      final decoded = jsonDecode(encodedItems) as List<dynamic>;
      return decoded
          .whereType<Map>()
          .map((item) => TrackedItem.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return <TrackedItem>[];
    }
  }

  Future<void> saveItems(List<TrackedItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode(items.map((item) => item.toJson()).toList());
    await prefs.setString(_libraryKey, payload);
  }
}
