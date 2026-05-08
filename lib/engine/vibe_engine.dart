import '../models/energy_fingerprint.dart';
import '../models/mood_profile.dart';
import '../models/track_feedback.dart';

double rankTrack({
  required EnergyFingerprint track,
  required MoodProfile userMood,
  TrackFeedback? feedback,
}) {
  double score = userMood.similarity(track);

  if (feedback != null) {
    score += feedback.score * 0.1;
  }

  return score;
}

String classifyVibe(EnergyFingerprint f) {
  if (f.energy > 0.8 && f.danceability > 0.7) {
    return "HIGH ENERGY";
  }

  if (f.valence < 0.3) {
    return "DARK / EMOTIONAL";
  }

  if (f.energy < 0.4) {
    return "CHILL / FLOATING";
  }

  if (f.valence > 0.7) {
    return "HAPPY / LIGHT";
  }

  return "BALANCED FLOW";
}