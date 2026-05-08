import '../models/energy_fingerprint.dart';
class MoodProfile {
  double avgEnergy = 0;
  double avgValence = 0;
  double avgDanceability = 0;
  double avgTempo = 0;

  int count = 0;

  void update(EnergyFingerprint f) {
    avgEnergy = ((avgEnergy * count) + f.energy) / (count + 1);
    avgValence = ((avgValence * count) + f.valence) / (count + 1);
    avgDanceability = ((avgDanceability * count) + f.danceability) / (count + 1);
    avgTempo = ((avgTempo * count) + f.tempo) / (count + 1);
    count++;
  }

  double similarity(EnergyFingerprint f) {
    return 1 -
        ((avgEnergy - f.energy).abs() * 0.4 +
            (avgValence - f.valence).abs() * 0.3 +
            (avgDanceability - f.danceability).abs() * 0.2 +
            (avgTempo - f.tempo).abs() / 200 * 0.1);
  }
}