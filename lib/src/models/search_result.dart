import 'media_type.dart';

class SearchResultItem {
  const SearchResultItem({
    required this.remoteId,
    required this.type,
    required this.title,
    required this.posterUrl,
    required this.releaseYear,
    required this.overview,
  });

  final String remoteId;
  final MediaType type;
  final String title;
  final String posterUrl;
  final int? releaseYear;
  final String overview;

  String get id => '${type.name}_$remoteId';

  factory SearchResultItem.fromOmdb(Map<String, dynamic> json) {
    final mediaType = MediaType.fromOmdb(json['Type'] as String? ?? 'movie');

    return SearchResultItem(
      remoteId: (json['imdbID'] as String? ?? '').trim(),
      type: mediaType,
      title: _sanitizeText(json['Title'] as String?, fallback: 'Untitled'),
      posterUrl: _normalizePosterUrl(json['Poster'] as String?),
      releaseYear: _parseYear(json['Year'] as String?),
      overview: '',
    );
  }

  SearchResultItem copyWith({
    String? remoteId,
    MediaType? type,
    String? title,
    String? posterUrl,
    int? releaseYear,
    String? overview,
  }) {
    return SearchResultItem(
      remoteId: remoteId ?? this.remoteId,
      type: type ?? this.type,
      title: title ?? this.title,
      posterUrl: posterUrl ?? this.posterUrl,
      releaseYear: releaseYear ?? this.releaseYear,
      overview: overview ?? this.overview,
    );
  }

  static int? _parseYear(String? rawYear) {
    if (rawYear == null || rawYear.isEmpty) {
      return null;
    }

    final match = RegExp(r'(\d{4})').firstMatch(rawYear);
    if (match == null) {
      return null;
    }

    return int.tryParse(match.group(1)!);
  }

  static String _sanitizeText(String? value, {required String fallback}) {
    final normalized = (value ?? '').trim();
    if (normalized.isEmpty || normalized == 'N/A') {
      return fallback;
    }
    return normalized;
  }

  static String _normalizePosterUrl(String? rawPoster) {
    final normalized = (rawPoster ?? '').trim();
    if (normalized.isEmpty || normalized == 'N/A') {
      return '';
    }
    return normalized;
  }
}
