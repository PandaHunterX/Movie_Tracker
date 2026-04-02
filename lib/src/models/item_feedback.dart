enum ItemFeedback {
  none,
  liked,
  disliked;

  String get label {
    switch (this) {
      case ItemFeedback.none:
        return 'None';
      case ItemFeedback.liked:
        return 'Liked';
      case ItemFeedback.disliked:
        return 'Disliked';
    }
  }

  static ItemFeedback fromJson(String rawValue) {
    return ItemFeedback.values.firstWhere(
      (value) => value.name == rawValue,
      orElse: () => ItemFeedback.none,
    );
  }
}
