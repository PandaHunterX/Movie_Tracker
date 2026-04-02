import 'item_feedback.dart';
import 'media_type.dart';
import 'season_entry.dart';
import 'track_status.dart';

class TrackedItem {
  const TrackedItem({
    required this.remoteId,
    required this.type,
    required this.title,
    required this.posterUrl,
    required this.releaseYear,
    required this.overview,
    required this.status,
    required this.feedback,
    required this.createdAt,
    required this.updatedAt,
    required this.seasons,
  });

  final String remoteId;
  final MediaType type;
  final String title;
  final String posterUrl;
  final int? releaseYear;
  final String overview;
  final TrackStatus status;
  final ItemFeedback feedback;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<SeasonEntry> seasons;

  String get id => '${type.name}_$remoteId';

  bool get isShow => type == MediaType.tv;

  int get watchedEpisodes {
    return seasons.fold<int>(
      0,
      (total, season) => total + season.watchedEpisodes,
    );
  }

  int get totalEpisodes {
    return seasons.fold<int>(
      0,
      (total, season) => total + season.totalEpisodes,
    );
  }

  double get progress {
    final total = totalEpisodes;
    if (total == 0) {
      switch (status) {
        case TrackStatus.planned:
          return 0;
        case TrackStatus.watching:
          return 0.5;
        case TrackStatus.completed:
          return 1;
      }
    }
    return watchedEpisodes / total;
  }

  TrackedItem copyWith({
    String? title,
    String? posterUrl,
    int? releaseYear,
    String? overview,
    TrackStatus? status,
    ItemFeedback? feedback,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<SeasonEntry>? seasons,
  }) {
    return TrackedItem(
      remoteId: remoteId,
      type: type,
      title: title ?? this.title,
      posterUrl: posterUrl ?? this.posterUrl,
      releaseYear: releaseYear ?? this.releaseYear,
      overview: overview ?? this.overview,
      status: status ?? this.status,
      feedback: feedback ?? this.feedback,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      seasons: seasons ?? this.seasons,
    );
  }

  TrackedItem withStatus(TrackStatus newStatus) {
    var updatedSeasons = seasons;
    if (isShow && seasons.isNotEmpty) {
      if (newStatus == TrackStatus.completed) {
        updatedSeasons = seasons
            .map(
              (season) => season.copyWith(
                episodes: season.episodes
                    .map((episode) => episode.copyWith(watched: true))
                    .toList(),
              ),
            )
            .toList();
      }

      if (newStatus == TrackStatus.planned) {
        updatedSeasons = seasons
            .map(
              (season) => season.copyWith(
                episodes: season.episodes
                    .map((episode) => episode.copyWith(watched: false))
                    .toList(),
              ),
            )
            .toList();
      }
    }

    return copyWith(
      status: newStatus,
      seasons: updatedSeasons,
      updatedAt: DateTime.now(),
    );
  }

  TrackedItem withFeedback(ItemFeedback nextFeedback) {
    return copyWith(
      feedback: nextFeedback,
      updatedAt: DateTime.now(),
    );
  }

  TrackedItem setEpisodeWatched({
    required int seasonNumber,
    required int episodeNumber,
    required bool watched,
  }) {
    if (!isShow) {
      return this;
    }

    final updatedSeasons = seasons.map((season) {
      if (season.seasonNumber != seasonNumber) {
        return season;
      }

      return season.copyWith(
        episodes: season.episodes
            .map(
              (episode) => episode.episodeNumber == episodeNumber
                  ? episode.copyWith(watched: watched)
                  : episode,
            )
            .toList(),
      );
    }).toList();

    final nextItem = copyWith(
      seasons: updatedSeasons,
      updatedAt: DateTime.now(),
    );

    if (nextItem.totalEpisodes == 0) {
      return nextItem;
    }

    if (nextItem.watchedEpisodes == nextItem.totalEpisodes) {
      return nextItem.copyWith(status: TrackStatus.completed);
    }

    if (nextItem.watchedEpisodes > 0) {
      return nextItem.copyWith(status: TrackStatus.watching);
    }

    return nextItem.copyWith(status: TrackStatus.planned);
  }

  Map<String, dynamic> toJson() {
    return {
      'remoteId': remoteId,
      'type': type.name,
      'title': title,
      'posterUrl': posterUrl,
      'releaseYear': releaseYear,
      'overview': overview,
      'status': status.name,
      'feedback': feedback.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'seasons': seasons.map((season) => season.toJson()).toList(),
    };
  }

  factory TrackedItem.fromJson(Map<String, dynamic> json) {
    final rawSeasons = json['seasons'] as List<dynamic>? ?? <dynamic>[];
    final rawRemoteId = json['remoteId'];

    return TrackedItem(
      remoteId: rawRemoteId == null ? '' : rawRemoteId.toString(),
      type: MediaType.fromJson(json['type'] as String? ?? MediaType.movie.name),
      title: json['title'] as String? ?? 'Untitled',
      posterUrl: json['posterUrl'] as String? ?? '',
      releaseYear: (json['releaseYear'] as num?)?.toInt(),
      overview: json['overview'] as String? ?? '',
      status: TrackStatus.fromJson(
        json['status'] as String? ?? TrackStatus.planned.name,
      ),
      feedback: ItemFeedback.fromJson(
        json['feedback'] as String? ?? ItemFeedback.none.name,
      ),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      seasons: rawSeasons
          .whereType<Map>()
          .map((season) =>
              SeasonEntry.fromJson(Map<String, dynamic>.from(season)))
          .toList(),
    );
  }
}
