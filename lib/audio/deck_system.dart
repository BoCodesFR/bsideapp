import 'package:spotify_sdk/spotify_sdk.dart';
import 'package:spotify_sdk/models/player_state.dart';
import '../audio/spotify_audio_engine.dart';
class DeckSystem {
  String? deckA; // currently playing
  String? deckB; // queued next

  final SpotifyAudioEngine engine;

  DeckSystem(this.engine);

  Future<void> loadDeckA(String uri) async {
    deckA = uri;
    await engine.play(uri);
  }

  Future<void> loadDeckB(String uri) async {
    deckB = uri;
    await engine.queue(uri);
  }

  Future<void> swapDecks() async {
    if (deckB != null) {
      await engine.play(deckB!);
      deckA = deckB;
      deckB = null;
    }
  }
}