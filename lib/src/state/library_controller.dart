import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/item_feedback.dart';
import '../models/media_type.dart';
import '../models/search_result.dart';
import '../models/season_entry.dart';
import '../models/track_status.dart';
import '../models/tracked_item.dart';
import '../services/local_library_store.dart';
import '../services/omdb_api_service.dart';

class LibraryController extends ChangeNotifier {
  LibraryController({
    LocalLibraryStore? store,
    OmdbApiService? apiService,
  })  : _store = store ?? LocalLibraryStore(),
        _apiService = apiService ?? OmdbApiService();

  final LocalLibraryStore _store;
  final OmdbApiService _apiService;

  final List<TrackedItem> _items = <TrackedItem>[];
  final Set<String> _busyResultIds = <String>{};

  List<SearchResultItem> _searchResults = <SearchResultItem>[];
  String _searchQuery = '';
  String? _errorMessage;
  bool _isInitializing = false;
  bool _isSearching = false;

  bool get isInitializing => _isInitializing;
  bool get isSearching => _isSearching;
  bool get apiConfigured => _apiService.isConfigured;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  UnmodifiableListView<TrackedItem> get items => UnmodifiableListView(_items);

  UnmodifiableListView<SearchResultItem> get searchResults {
    return UnmodifiableListView(_searchResults);
  }

  List<TrackedItem> get recentlyTracked {
    final copy = List<TrackedItem>.from(_items)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy.take(8).toList();
  }

  List<TrackedItem> get continueWatching {
    final filtered = _items.where((item) {
      return item.type == MediaType.tv &&
          item.status == TrackStatus.watching &&
          item.progress < 1;
    }).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return filtered;
  }

  List<TrackedItem> itemsByStatus(TrackStatus status) {
    final filtered = _items.where((item) => item.status == status).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return filtered;
  }

  bool isBusyResult(String resultId) => _busyResultIds.contains(resultId);

  bool isTracked(String itemId) {
    return _items.any((item) => item.id == itemId);
  }

  TrackedItem? findById(String itemId) {
    try {
      return _items.firstWhere((item) => item.id == itemId);
    } catch (_) {
      return null;
    }
  }

  Future<void> initialize() async {
    if (_isInitializing) {
      return;
    }

    _isInitializing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loadedItems = await _store.loadItems();
      _items
        ..clear()
        ..addAll(loadedItems);
    } catch (_) {
      _errorMessage = 'Could not load local library.';
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> search(String query) async {
    _searchQuery = query;
    _errorMessage = null;

    if (query.trim().isEmpty) {
      _searchResults = <SearchResultItem>[];
      notifyListeners();
      return;
    }

    if (!apiConfigured) {
      _searchResults = <SearchResultItem>[];
      _errorMessage =
          'OMDb key missing. Run with --dart-define=OMDB_API_KEY=your_key';
      notifyListeners();
      return;
    }

    _isSearching = true;
    notifyListeners();

    try {
      _searchResults = await _apiService.search(query);
    } catch (error) {
      _searchResults = <SearchResultItem>[];
      _errorMessage = error.toString();
    } finally {
      _isSearching = false;
      notifyListeners();
    }
  }

  Future<void> clearSearch() async {
    _searchQuery = '';
    _searchResults = <SearchResultItem>[];
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> addFromSearch(SearchResultItem result) async {
    if (isTracked(result.id) || isBusyResult(result.id)) {
      return;
    }

    _busyResultIds.add(result.id);
    _errorMessage = null;
    notifyListeners();

    try {
      var title = result.title;
      var posterUrl = result.posterUrl;
      var releaseYear = result.releaseYear;
      var overview = result.overview;
      var seasons = <SeasonEntry>[];

      if (apiConfigured) {
        final details = await _apiService.fetchContentDetails(result);
        title = details.title;
        posterUrl = details.posterUrl;
        releaseYear = details.releaseYear;
        overview = details.overview;
        seasons = details.seasons;
      }

      final now = DateTime.now();
      final trackedItem = TrackedItem(
        remoteId: result.remoteId,
        type: result.type,
        title: title,
        posterUrl: posterUrl,
        releaseYear: releaseYear,
        overview: overview,
        status: TrackStatus.planned,
        feedback: ItemFeedback.none,
        createdAt: now,
        updatedAt: now,
        seasons: seasons,
      );

      _items.insert(0, trackedItem);
      await _persistItems();
    } catch (error) {
      _errorMessage = error.toString();
    } finally {
      _busyResultIds.remove(result.id);
      notifyListeners();
    }
  }

  Future<void> updateStatus(String itemId, TrackStatus status) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      return;
    }

    _items[index] = _items[index].withStatus(status);
    await _persistItems();
    notifyListeners();
  }

  Future<void> updateFeedback(String itemId, ItemFeedback feedback) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      return;
    }

    final current = _items[index];
    final nextFeedback =
        current.feedback == feedback ? ItemFeedback.none : feedback;

    _items[index] = current.withFeedback(nextFeedback);
    await _persistItems();
    notifyListeners();
  }

  Future<void> removeItem(String itemId) async {
    final previousLength = _items.length;
    _items.removeWhere((item) => item.id == itemId);
    if (_items.length == previousLength) {
      return;
    }

    await _persistItems();
    notifyListeners();
  }

  Future<void> toggleEpisodeWatched({
    required String itemId,
    required int seasonNumber,
    required int episodeNumber,
    required bool watched,
  }) async {
    final index = _items.indexWhere((item) => item.id == itemId);
    if (index == -1) {
      return;
    }

    _items[index] = _items[index].setEpisodeWatched(
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      watched: watched,
    );

    await _persistItems();
    notifyListeners();
  }

  String progressLabel(TrackedItem item) {
    if (item.type == MediaType.movie) {
      return item.status.label;
    }

    if (item.totalEpisodes == 0) {
      return 'No episode data';
    }

    return '${item.watchedEpisodes}/${item.totalEpisodes} episodes watched';
  }

  Future<void> _persistItems() async {
    try {
      await _store.saveItems(_items);
    } catch (_) {
      _errorMessage = 'Could not save your local library.';
    }
  }
}
