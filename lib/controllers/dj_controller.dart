import '../audio/spotify_audio_engine.dart';
import '../audio/mixer.dart';
import '../audio/deck_system.dart';
class DJController {
  final SpotifyAudioEngine audio;
  final DeckSystem decks;
  final Mixer mixer;

  DJController(this.audio, this.decks, this.mixer);

  Future<void> playTrack(String uri) async {
    await decks.loadDeckA(uri);
  }

  Future<void> queueNext(String uri) async {
    await decks.loadDeckB(uri);
  }

  Future<void> next() async {
    if (decks.deckB != null) {
      await mixer.crossfadeToNext(decks.deckB!);
      decks.deckA = decks.deckB;
      decks.deckB = null;
    }
  }

  Future<void> pause() => audio.pause();
  Future<void> resume() => audio.resume();
}