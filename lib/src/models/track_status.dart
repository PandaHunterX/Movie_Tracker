enum TrackStatus {
  planned,
  watching,
  completed;

  String get label {
    switch (this) {
      case TrackStatus.planned:
        return 'Planned';
      case TrackStatus.watching:
        return 'Watching';
      case TrackStatus.completed:
        return 'Completed';
    }
  }

  static TrackStatus fromJson(String rawValue) {
    return TrackStatus.values.firstWhere(
      (status) => status.name == rawValue,
      orElse: () => TrackStatus.planned,
    );
  }
}
