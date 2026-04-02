enum MediaType {
  movie,
  tv;

  String get label {
    switch (this) {
      case MediaType.movie:
        return 'Movie';
      case MediaType.tv:
        return 'TV Show';
    }
  }

  String get apiValue {
    switch (this) {
      case MediaType.movie:
        return 'movie';
      case MediaType.tv:
        return 'tv';
    }
  }

  static MediaType fromJson(String rawValue) {
    return rawValue == MediaType.tv.name ? MediaType.tv : MediaType.movie;
  }

  static MediaType fromTmdb(String rawValue) {
    return rawValue == 'tv' ? MediaType.tv : MediaType.movie;
  }

  static MediaType fromOmdb(String rawValue) {
    return rawValue == 'series' ? MediaType.tv : MediaType.movie;
  }
}
