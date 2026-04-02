class EpisodeEntry {
  const EpisodeEntry({
    required this.seasonNumber,
    required this.episodeNumber,
    required this.name,
    required this.watched,
    this.airDate,
  });

  final int seasonNumber;
  final int episodeNumber;
  final String name;
  final bool watched;
  final String? airDate;

  EpisodeEntry copyWith({
    String? name,
    bool? watched,
    String? airDate,
  }) {
    return EpisodeEntry(
      seasonNumber: seasonNumber,
      episodeNumber: episodeNumber,
      name: name ?? this.name,
      watched: watched ?? this.watched,
      airDate: airDate ?? this.airDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'seasonNumber': seasonNumber,
      'episodeNumber': episodeNumber,
      'name': name,
      'watched': watched,
      'airDate': airDate,
    };
  }

  factory EpisodeEntry.fromJson(Map<String, dynamic> json) {
    return EpisodeEntry(
      seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 0,
      episodeNumber: (json['episodeNumber'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'Episode',
      watched: json['watched'] as bool? ?? false,
      airDate: json['airDate'] as String?,
    );
  }
}
