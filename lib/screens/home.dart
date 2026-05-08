import '../audio/spotify_audio_engine.dart';
import '../audio/mixer.dart';
import '../audio/deck_system.dart';
import '../controllers/dj_controller.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  late final SpotifyAudioEngine engine;
  late final DJController djController;

  @override
  void initState() {
    super.initState();

    engine = SpotifyAudioEngine();

    final decks = DeckSystem(engine);
    final mixer = Mixer(engine);

    djController = DJController(
      engine,
      decks,
      mixer,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(),
    );
  }
}