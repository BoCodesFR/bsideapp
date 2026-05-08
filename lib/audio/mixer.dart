import '../audio/spotify_audio_engine.dart';
class Mixer {
  final SpotifyAudioEngine engine;

  Mixer(this.engine);

  Future<void> crossfadeToNext(String nextUri) async {
    // 1. preload next track
    await engine.queue(nextUri);

    // 2. slight delay (simulate fade)
    await Future.delayed(const Duration(seconds: 2));

    // 3. switch playback
    await engine.play(nextUri);
  }
}