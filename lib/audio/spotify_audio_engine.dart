import 'package:spotify_sdk/spotify_sdk.dart';
import 'package:spotify_sdk/models/player_state.dart';

class SpotifyAudioEngine {
  Future<void> play(String uri) async {
    await SpotifySdk.play(spotifyUri: uri);
  }

  Future<void> pause() async {
    await SpotifySdk.pause();
  }

  Future<void> resume() async {
    await SpotifySdk.resume();
  }

  Future<void> queue(String uri) async {
    await SpotifySdk.queue(spotifyUri: uri);
  }

  Future<PlayerState?> state() async {
    return await SpotifySdk.getPlayerState();
  }
}