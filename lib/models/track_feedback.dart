class TrackFeedback {
  final String trackId;
  int skips;
  int fullPlays;

  TrackFeedback({
    required this.trackId,
    this.skips = 0,
    this.fullPlays = 0,
  });

  double get score => fullPlays - (skips * 1.5);
}