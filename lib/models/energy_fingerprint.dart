class EnergyFingerprint {
  final double energy;
  final double valence;
  final double danceability;
  final double tempo;

  EnergyFingerprint({
    required this.energy,
    required this.valence,
    required this.danceability,
    required this.tempo,
  });

  double get moodScore =>
      (energy * 0.4) +
          (valence * 0.3) +
          (danceability * 0.2) +
          (tempo / 200 * 0.1);
}