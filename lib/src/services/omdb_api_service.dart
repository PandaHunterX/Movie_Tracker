import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/episode_entry.dart';
import '../models/search_result.dart';
import '../models/season_entry.dart';

class ApiNotConfiguredException implements Exception {
  const ApiNotConfiguredException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiRequestException implements Exception {
  const ApiRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OmdbContentDetails {
  const OmdbContentDetails({
    required this.title,
    required this.posterUrl,
    required this.releaseYear,
    required this.overview,
    required this.seasons,
  });

  final String title;
  final String posterUrl;
  final int? releaseYear;
  final String overview;
  final List<SeasonEntry> seasons;
}

class OmdbApiService {
  OmdbApiService({
    String? apiKey,
    http.Client? client,
  })  : _apiKey = (apiKey ??
                const String.fromEnvironment('OMDB_API_KEY',
                    defaultValue: '447ba65b'))
            .trim(),
        _client = client ?? http.Client();

  final String _apiKey;
  final http.Client _client;

  bool get isConfigured => _apiKey.isNotEmpty;

  Future<List<SearchResultItem>> search(String query) async {
    final normalizedQuery = query.trim();
    if (normalizedQuery.isEmpty) {
      return <SearchResultItem>[];
    }

    _ensureConfigured();

    final resultsByType = await Future.wait(<Future<List<SearchResultItem>>>[
      _searchByType(normalizedQuery, 'movie'),
      _searchByType(normalizedQuery, 'series'),
    ]);

    final seen = <String>{};
    final combined = <SearchResultItem>[];

    for (final item in <SearchResultItem>[
      ...resultsByType[0],
      ...resultsByType[1],
    ]) {
      if (item.remoteId.isEmpty || seen.contains(item.remoteId)) {
        continue;
      }
      seen.add(item.remoteId);
      combined.add(item);
    }

    combined.sort((a, b) {
      final yearA = a.releaseYear ?? -1;
      final yearB = b.releaseYear ?? -1;
      return yearB.compareTo(yearA);
    });

    return combined;
  }

  Future<OmdbContentDetails> fetchContentDetails(
      SearchResultItem result) async {
    _ensureConfigured();

    final detailsJson = await _getJson(
      _buildUri(<String, String>{
        'i': result.remoteId,
        'plot': 'short',
      }),
      allowNotFound: true,
    );

    var title = result.title;
    var posterUrl = result.posterUrl;
    var releaseYear = result.releaseYear;
    var overview = result.overview;

    if (!_isNegativeResponse(detailsJson)) {
      title = _sanitizeText(detailsJson['Title'] as String?, fallback: title);
      posterUrl = _normalizePosterUrl(
        detailsJson['Poster'] as String?,
        fallback: posterUrl,
      );
      releaseYear = _parseYear(detailsJson['Year'] as String?) ?? releaseYear;
      overview = _sanitizePlot(detailsJson['Plot'] as String?);
    }

    var seasons = <SeasonEntry>[];
    if (result.type.apiValue == 'tv') {
      final totalSeasons = int.tryParse(
        (detailsJson['totalSeasons'] as String? ?? '').trim(),
      );
      seasons = await fetchTvSeasons(
        result.remoteId,
        totalSeasons: totalSeasons,
      );
    }

    return OmdbContentDetails(
      title: title,
      posterUrl: posterUrl,
      releaseYear: releaseYear,
      overview: overview,
      seasons: seasons,
    );
  }

  Future<List<SeasonEntry>> fetchTvSeasons(
    String showId, {
    int? totalSeasons,
  }) async {
    _ensureConfigured();

    var seasonCount = totalSeasons ?? 0;

    if (seasonCount <= 0) {
      final detailJson = await _getJson(
        _buildUri(<String, String>{
          'i': showId,
          'plot': 'short',
        }),
        allowNotFound: true,
      );

      seasonCount = int.tryParse(
            (detailJson['totalSeasons'] as String? ?? '').trim(),
          ) ??
          0;
    }

    if (seasonCount <= 0) {
      return <SeasonEntry>[];
    }

    final seasons = <SeasonEntry>[];

    for (var seasonNumber = 1; seasonNumber <= seasonCount; seasonNumber++) {
      final seasonJson = await _getJson(
        _buildUri(<String, String>{
          'i': showId,
          'Season': '$seasonNumber',
        }),
        allowNotFound: true,
      );

      if (_isNegativeResponse(seasonJson)) {
        continue;
      }

      final rawEpisodes =
          seasonJson['Episodes'] as List<dynamic>? ?? <dynamic>[];

      final mappedEpisodes = rawEpisodes
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();

      final episodes = mappedEpisodes.asMap().entries.map((entry) {
        final index = entry.key;
        final episode = entry.value;
        final parsedEpisodeNumber =
            int.tryParse((episode['Episode'] as String? ?? '').trim());
        final episodeNumber = parsedEpisodeNumber ?? (index + 1);

        final title = _sanitizeText(
          episode['Title'] as String?,
          fallback: 'Episode $episodeNumber',
        );

        final released = (episode['Released'] as String? ?? '').trim();

        return EpisodeEntry(
          seasonNumber: seasonNumber,
          episodeNumber: episodeNumber,
          name: title,
          watched: false,
          airDate: released.isEmpty || released == 'N/A' ? null : released,
        );
      }).toList()
        ..sort((a, b) => a.episodeNumber.compareTo(b.episodeNumber));

      seasons.add(
        SeasonEntry(
          seasonNumber: seasonNumber,
          name: 'Season $seasonNumber',
          episodes: episodes,
        ),
      );
    }

    return seasons;
  }

  Future<List<SearchResultItem>> _searchByType(
    String query,
    String type,
  ) async {
    final json = await _getJson(
      _buildUri(<String, String>{
        's': query,
        'type': type,
        'page': '1',
      }),
      allowNotFound: true,
    );

    if (_isNegativeResponse(json)) {
      return <SearchResultItem>[];
    }

    final rawResults = json['Search'] as List<dynamic>? ?? <dynamic>[];

    return rawResults
        .whereType<Map>()
        .map((entry) =>
            SearchResultItem.fromOmdb(Map<String, dynamic>.from(entry)))
        .where((item) => item.remoteId.isNotEmpty)
        .toList();
  }

  Uri _buildUri(Map<String, String> params) {
    return Uri.https('www.omdbapi.com', '/', <String, String>{
      'apikey': _apiKey,
      ...params,
    });
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {
    bool allowNotFound = false,
  }) async {
    try {
      final response =
          await _client.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiRequestException(
          'OMDb request failed (${response.statusCode}). Check API key and network.',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiRequestException('Unexpected API response format.');
      }

      if (_isNegativeResponse(decoded)) {
        final errorMessage =
            (decoded['Error'] as String? ?? 'Unknown OMDb error.').trim();
        if (allowNotFound && _isNonFatalOmdbError(errorMessage)) {
          return decoded;
        }
        throw ApiRequestException(errorMessage);
      }

      return decoded;
    } on SocketException {
      throw const ApiRequestException('No internet connection.');
    } on TimeoutException {
      throw const ApiRequestException('OMDb request timed out.');
    } on FormatException {
      throw const ApiRequestException('Could not parse API response.');
    }
  }

  bool _isNegativeResponse(Map<String, dynamic> json) {
    return (json['Response'] as String? ?? '').toLowerCase() == 'false';
  }

  bool _isNonFatalOmdbError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('not found') || lower.contains('too many results');
  }

  int? _parseYear(String? rawYear) {
    if (rawYear == null || rawYear.isEmpty || rawYear == 'N/A') {
      return null;
    }
    final match = RegExp(r'(\d{4})').firstMatch(rawYear);
    if (match == null) {
      return null;
    }
    return int.tryParse(match.group(1)!);
  }

  String _sanitizeText(String? value, {required String fallback}) {
    final normalized = (value ?? '').trim();
    if (normalized.isEmpty || normalized == 'N/A') {
      return fallback;
    }
    return normalized;
  }

  String _sanitizePlot(String? plot) {
    final normalized = (plot ?? '').trim();
    if (normalized.isEmpty || normalized == 'N/A') {
      return '';
    }
    return normalized;
  }

  String _normalizePosterUrl(String? rawPoster, {required String fallback}) {
    final normalized = (rawPoster ?? '').trim();
    if (normalized.isEmpty || normalized == 'N/A') {
      return fallback;
    }
    return normalized;
  }

  void _ensureConfigured() {
    if (!isConfigured) {
      throw const ApiNotConfiguredException(
        'OMDB_API_KEY is missing. Run with --dart-define=OMDB_API_KEY=your_key',
      );
    }
  }
}
