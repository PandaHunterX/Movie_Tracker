import 'episode_entry.dart';

class SeasonEntry {
  const SeasonEntry({
    required this.seasonNumber,
    required this.name,
    required this.episodes,
  });

  final int seasonNumber;
  final String name;
  final List<EpisodeEntry> episodes;

  int get watchedEpisodes =>
      episodes.where((episode) => episode.watched).length;

  int get totalEpisodes => episodes.length;

  SeasonEntry copyWith({
    String? name,
    List<EpisodeEntry>? episodes,
  }) {
    return SeasonEntry(
      seasonNumber: seasonNumber,
      name: name ?? this.name,
      episodes: episodes ?? this.episodes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'seasonNumber': seasonNumber,
      'name': name,
      'episodes': episodes.map((episode) => episode.toJson()).toList(),
    };
  }

  factory SeasonEntry.fromJson(Map<String, dynamic> json) {
    final rawEpisodes = json['episodes'] as List<dynamic>? ?? <dynamic>[];
    return SeasonEntry(
      seasonNumber: (json['seasonNumber'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? 'Season',
      episodes: rawEpisodes
          .whereType<Map>()
          .map((episode) =>
              EpisodeEntry.fromJson(Map<String, dynamic>.from(episode)))
          .toList(),
    );
  }
}
