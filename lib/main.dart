import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'services/feed_service.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';


import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:spotify_sdk/spotify_sdk.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:youtube_scrape_api/youtube_scrape_api.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:provider/provider.dart';

import 'package:video_player/video_player.dart';

// ✅ ONLY ONE VERSION EACH (IMPORTANT)
import 'package:youtube_player_flutter/youtube_player_flutter.dart' as yt;
import 'package:just_audio/just_audio.dart' as audio;

import 'models/feed_post.dart';
import 'models/mood_profile.dart';
import 'models/energy_fingerprint.dart';
import 'models/track_feedback.dart';

import 'package:audio_session/audio_session.dart';



// IMPORTANT: Ensure these imports match your actual file names
// import 'screens/registration_screen.dart';
// import 'screens/dashboard_screen.dart';

// Global instance for Google Sign-In
final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // If you are using flutter_inappwebview
  if (Platform.isAndroid) {
    await InAppWebViewController.setWebContentsDebuggingEnabled(true);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => FeedService([]),
        ),
      ],
      child: const BsideApp(),
    ),
  );
}

class BsideApp extends StatelessWidget {
  const BsideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
      ),
      // START HERE: This ensures you see the logo and circle every time
      home: const LogoLoadingScreen(),
    );
  }
}

// --- THE ANIMATED SPLASH & DECISION ENGINE ---
class LogoLoadingScreen extends StatefulWidget {
  const LogoLoadingScreen({super.key});

  @override
  State<LogoLoadingScreen> createState() => _LogoLoadingScreenState();
}

class _LogoLoadingScreenState extends State<LogoLoadingScreen> {
  bool _movedUp = false;
  bool _showLoader = false;

  @override
  void initState() {
    super.initState();

    // 1. Start the "Slide Up" animation
    Timer(const Duration(milliseconds: 800), () {
      setState(() => _movedUp = true);
    });

    // 2. Show the Loading Circle
    Timer(const Duration(milliseconds: 1400), () {
      setState(() => _showLoader = true);
    });

    // 3. The Decision Logic (4 seconds total)
    Timer(const Duration(seconds: 4), () async {
      final prefs = await SharedPreferences.getInstance();
      final bool isComplete = prefs.getBool('isSetupComplete') ?? false;
      final String? savedName = prefs.getString('userName');
      final String? savedPath = prefs.getString('userImage');

      if (!mounted) return;

      if (isComplete) {
        // Go straight to Dashboard with your saved Persona
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              // If savedName is null, it means Step 1 above didn't save correctly!
              userName: savedName ?? "Guest",
              userImage: savedPath != null ? File(savedPath) : null,
            ),
          ),
        );
      } else {
        // New user? Go to Login/Registration
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const RegistrationScreen()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // YOUR SLIDING LOGO
          AnimatedAlign(
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeInOutExpo,
            alignment: _movedUp ? const Alignment(0, -0.15) : Alignment.center,
            child: SizedBox(
                height: 180,
                child: Image.asset('assets/bsidelogo.png')
            ),
          ),

          // YOUR LOADING CIRCLE
          Align(
            alignment: const Alignment(0, 0.25),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 500),
              opacity: _showLoader ? 1.0 : 0.0,
              child: const CircularProgressIndicator(
                color: Color(0xFFFF4500), // Your signature orange
                strokeWidth: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  // 1. New variable to track setup status
  bool _isComplete = false;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: "60255333329-sftk5pde6uukj11gtrdg6mruflr0sfb7.apps.googleusercontent.com",
  );

  @override
  void initState() {
    super.initState();
    _checkIfComplete(); // 2. Check memory as soon as the screen loads
  }

  Future<void> _checkIfComplete() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isComplete = prefs.getBool('isSetupComplete') ?? false;
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The "Hip" Urban greeting
            Text(_isComplete ? "WELCOME BACK" : "SAVE YOUR VIBE",
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1)),

            const SizedBox(height: 10),

            Text(_isComplete ? "Sign in to access your dashboard." : "Create an account to archive your logs.",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white38)),

            const SizedBox(height: 50),

            // GOOGLE LOGIN BUTTON
            _loginButton(Icons.g_mobiledata, "CONTINUE WITH GOOGLE", Colors.white, Colors.black, () async {
              try {
                final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

                if (googleUser != null && mounted) {
                  // ACCESS THE VAULT
                  final prefs = await SharedPreferences.getInstance();

                  // 1. Check if the "B-Side" persona already exists
                  bool setupDone = prefs.getBool('isSetupComplete') ?? false;
                  String? savedName = prefs.getString('userName');
                  String? savedPath = prefs.getString('userImage');

                  if (!mounted) return;

                  if (setupDone) {
                    // --- JUMP STRAIGHT TO DASHBOARD WITH SAVED DATA ---
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => DashboardScreen(
                          // Priority: Custom B-Side Name -> Google Name -> Default
                          userName: savedName ?? googleUser.displayName ?? "USER",
                          userImage: savedPath != null ? File(savedPath) : null,
                        ),
                      ),
                          (route) => false,
                    );
                  } else {
                    // --- NEW USER: Send to Setup ---
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProfileSetupScreen(initialName: googleUser.displayName),
                      ),
                    );
                  }
                }
              } catch (error) {
                print("Sign-In Error: $error");
              }
            }),

            const SizedBox(height: 15),

            // Only show Email if they are a brand new user
            if (!_isComplete)
              _loginButton(Icons.email_outlined, "CONTINUE WITH EMAIL", Colors.white10, Colors.white, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileSetupScreen())
                );
              }),
          ],
        ),
      ),
    );
  }

  // Helper for buttons
  Widget _loginButton(IconData icon, String text, Color bg, Color textColor, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: textColor,
          padding: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(text, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
    );
  }
}

  // This helper method is now correctly placed INSIDE the State class
  Widget _loginButton(IconData icon, String label, Color bg, Color text, VoidCallback tap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: text,
          padding: const EdgeInsets.all(18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        onPressed: tap,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
      ),
    );
  }
 // <--- Only one bracket here!
class ProfileSetupScreen extends StatefulWidget {
  final String? initialName; // Receives name from Google login
  const ProfileSetupScreen({super.key, this.initialName});

  @override State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  late TextEditingController _nameController;
  bool _isUploadingPhoto = false; // To show the "Welcome, Name" phase
  File? _image;
  final ImagePicker _picker = ImagePicker();
  // 1. THE PICKER: This just selects the photo from the gallery
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        final File file = File(pickedFile.path);

        // 1. Save to memory so it stays when the app restarts
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userImage', pickedFile.path);

        // 2. USE THE CORRECT VARIABLE NAME HERE
        setState(() {
          _image = file; // Changed from _activeProfilePicture to _image
        });

        print("Image selected for setup: ${pickedFile.path}");
      }
    } catch (e) {
      print("Error picking image: $e");
    }
  }
// 2. THE SAVER: This runs when you hit "Continue" or "Finish"
  Future<void> _finishSetup() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. SAVE THE DATA PERMANENTLY
    String nameToSave = _nameController.text.trim();
    await prefs.setString('userName', nameToSave);
    await prefs.setBool('isSetupComplete', true);

    // USE _image HERE (The local variable in your State class)
    if (_image != null) {
      await prefs.setString('userImage', _image!.path);
    }

    // 2. SET THE FLAG


    if (!mounted) return;

    // 3. GO TO DASHBOARD
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(
          userName: nameToSave,
          userImage: _image, // Pass the local _image variable
        ),
      ),
          (route) => false,
    );
  }

  @override
  void initState() {
    super.initState();
    // Pre-fill the name if Google provided one
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(40.0),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          child: _isUploadingPhoto ? _buildPhotoStep() : _buildNameStep(),
        ),
      ),
    );
  }

  // --- STEP 1: NAME & BIRTHDAY ---
  Widget _buildNameStep() {
    return Column(
      key: const ValueKey(1),
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("ABOUT YOU", style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
        const SizedBox(height: 40),
        TextField(
          controller: _nameController,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            hintText: "What's your name?",
            filled: true,
            fillColor: Colors.white10,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF4500),
              padding: const EdgeInsets.all(18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),
            onPressed: () {
              if (_nameController.text.isNotEmpty) {
                setState(() => _isUploadingPhoto = true);
              }
            },
            child: const Text("CONTINUE", style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
      ],
    );
  }

  // --- STEP 2: PROFILE PICTURE ---
  Widget _buildPhotoStep() {
    return Column(
      key: const ValueKey(2),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text("WELCOME, ${_nameController.text.toUpperCase()}",
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -1)),
        const SizedBox(height: 10),
        const Text("Let's put a face to the vibe.", style: TextStyle(color: Colors.white38)),
        const SizedBox(height: 50),

        // The Profile Circle
        Stack(
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white10,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFF4500), width: 2),
                // SHOW THE IMAGE HERE
                image: _image != null
                    ? DecorationImage(image: FileImage(_image!), fit: BoxFit.cover)
                    : null,
              ),
              // Only show the icon if no image is selected
              child: _image == null
                  ? const Icon(Icons.person_outline, size: 60, color: Colors.white24)
                  : null,
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: CircleAvatar(
                backgroundColor: const Color(0xFFFF4500),
                radius: 20,
                child: IconButton(
                  icon: const Icon(Icons.add_a_photo, size: 18, color: Colors.white),
                  onPressed: _pickImage, // TRIGGERS THE PICKER
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 60),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.all(18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            ),

            onPressed: () {
              // Now move to Spotify Sync and pass the name!
              Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SpotifySyncScreen(userName: _nameController.text, userImage: _image,
                      ),
                  )
              );
            },
            child: const Text("FINISH SETUP", style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                    builder: (_) => SpotifySyncScreen(userName: _nameController.text) // Pass it here
                )
            );
          },
          child: const Text("Skip for now", style: TextStyle(color: Colors.white24)),
        ),
      ],
    );
  }
}
// --- 2. THE SYNC SCREEN ---
class SpotifySyncScreen extends StatefulWidget {
  // 1. Declare the variable first
  final String userName;
  final File? userImage;
  // 2. Use a single constructor that requires that variable
  const SpotifySyncScreen({super.key, required this.userName, this.userImage,});

  @override
  State<SpotifySyncScreen> createState() => _SpotifySyncScreenState();

}
class _SpotifySyncScreenState extends State<SpotifySyncScreen> {
  late TextEditingController _nameController;
  bool _isConnecting = false;
  final String clientId = "fd332ea03dff4388b4c6ef8f9c94274a";
  final String redirectUri = "bsideapp://auth";

  // 1. Added the Listener variable
  late final AppLifecycleListener _listener;

  @override
  void initState() {
    super.initState();

    // 2. THIS IS THE KEY: Initialize the controller with the name from above
    _nameController = TextEditingController(text: widget.userName);

    // 3. Your Listener logic
    _listener = AppLifecycleListener(
      onResume: () async {
        if (_isConnecting && mounted) {
          SharedPreferences prefs = await SharedPreferences.getInstance();

          // 1. CRITICAL: Save everything one last time before switching
          String finalName = _nameController.text.trim();
          await prefs.setString('userName', finalName);
          await prefs.setBool('isSetupComplete', true);
          // Image path is already saved by the picker, so we're good there.

          if (!mounted) return;

          // 2. Clear the stack so they can't go back to setup
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DashboardScreen(
                    userName: finalName,
                    userImage: widget.userImage,
                  ),
            ),
                (route) => false,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _listener.dispose();
    super.dispose();
  }

  void _finishSetup() async {
    final prefs = await SharedPreferences.getInstance();

    // Grab the data we just saved
    String? savedName = prefs.getString('userName');
    String? savedImagePath = prefs.getString('userImage');
    File? savedImage = savedImagePath != null ? File(savedImagePath) : null;

    if (!mounted) return;

    // Now pass them into the Dashboard
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => DashboardScreen(
          userName: savedName ?? "B-Side User",
          userImage: savedImage,
        ),
      ),
          (route) => false,
    );
  }

  // 3. THE FUNCTION (Must be inside these brackets!)
  Future<void> _launchSpotify() async {
    if (_isConnecting) return;

    setState(() => _isConnecting = true);

    try {
      // 1. Trigger the actual Spotify SDK Connection
      // We use the 'clientId' variable you defined!
      bool result = await SpotifySdk.connectToSpotifyRemote(
        clientId: clientId,
        redirectUrl: "bsideapp://auth",
        scope: "user-read-recently-played,user-top-read,user-read-private",
      );

      if (result) {
        // 2. Get the Access Token
        var token = await SpotifySdk.getAccessToken(
          clientId: clientId,
          redirectUrl: "bsideapp://auth",
          scope: "user-read-recently-played",
        );

        // 3. SAVE EVERYTHING
        final prefs = await SharedPreferences.getInstance();

        // Save Name & Token
        await prefs.setString('userName', _nameController.text.trim());
        await prefs.setString('spotifyToken', token);

        // Lock the gate for next time
        await prefs.setBool('isSetupComplete', true);

        // 4. ENTER B-SIDE
        _finishSetup();
      }
    } catch (e) {
      print("Spotify Sync Error: $e");
      if (mounted) {
        setState(() => _isConnecting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Spotify sync failed. Check your connection!")),
        );
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.graphic_eq, size: 50, color: Color(0xFF1DB954)),
            const SizedBox(height: 40),
            const Text(
              "WELCOME!",
              style: TextStyle(fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.5),
            ),
            const SizedBox(height: 10),
            const Text(
              "First, let's get connected.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16,
                  color: Colors.white54,
                  fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 60),


            // --- BUTTON 1: SPOTIFY ---
            // --- THE POWER BUTTON: CONNECT & SYNC ---
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1DB954), // Spotify Green
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.all(22),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
                onPressed: _isConnecting ? null : () async {
                  if (_nameController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Please enter a name first!")),
                    );
                    return;
                  }

                  // --- STEP 1: SAVE IMMEDIATELY ---
                  final prefs = await SharedPreferences.getInstance();
                  String finalName = _nameController.text.trim();

                  await prefs.setString('userName', finalName);
                  await prefs.setBool('isSetupComplete', true);
                  if (widget.userImage != null) {
                    await prefs.setString('userImage', widget.userImage!.path);
                  }

                  // --- STEP 2: TRY SPOTIFY ---
                  // If this fails, the user is still 'saved' in the vault!
                  await _launchSpotify();
                },
                child: _isConnecting
                    ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        color: Colors.black, strokeWidth: 2))
                    : const Text("CONNECT & SYNC VIBE",
                    style: TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// --- 3. THE DASHBOARD ---
// (Paste your full DashboardScreen and _DashboardScreenState here)


class DashboardScreen extends StatefulWidget {

  final String userName;
  final File? userImage;


  const DashboardScreen({super.key, required this.userName,this.userImage,});



  @override State<DashboardScreen> createState() => _DashboardScreenState();

}



class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final ImagePicker _picker = ImagePicker();


  // 1. DYNAMIC STATE VARIABLES
  File? _activeProfilePicture; // The "Live" photo that updates everywhere
  File? _selectedPostImage;
  // Temporary storage for a photo you're currently posting
  int _currentIndex = 0;
  int _selectedDateIndex = 3;  // Index 3 is "Today"
  int _selectedFriendIndex = 0;
  bool _showPersonalMood = true;
  String? _currentName;
  Color _vibeColor = const Color(0xFFFF4500);
  Color _vibeAccent = Colors.white70;
  String? _lastPaletteUrl;
  bool _isMuted = true;
  MoodProfile _moodProfile = MoodProfile();
  Map<String, TrackFeedback> _feedbackMap = {};
  List<dynamic> _recommendedAlbums = [];
  String? _currentTrackId;
  bool _isLoading = true;
  List<dynamic> _recentTracks = [];
  List<dynamic> _topArtists = [];        // New
  List<dynamic> _recommendedTracks = [];
  List<dynamic> _spotifyTracks = []; // Holds the actual songs from the API
  bool _isLoadingMusic = true;       // Shows a spinner while fetching
  yt.YoutubePlayerController? _homeYtController;
  yt.YoutubePlayerController? _studioYtController;
  bool _isVideoReady = false; // Controls the transition from Image to Video
  final Map<String, String> _videoCache = {};
  Map<String, dynamic>? _deckATrack;
  Map<String, dynamic>? _deckBTrack;
  VideoPlayerController? _videoController;
  late List<DateTime> dynamicDates;
  late AnimationController _controllerA;
  late AnimationController _controllerB;
  List<dynamic> tracks = [];
  final audio.AudioPlayer _playerA = audio.AudioPlayer();
  final audio.AudioPlayer _playerB = audio.AudioPlayer();
  double _crossfader = 0.5;
  double _progressA = 0.0;
  double _progressB = 0.0;



  // 2. DATA LISTS
  final List<FeedPost> communityFeed = [];


  final List<Map<String, String>> friends = [
    {"name": "ALL", "image": ""},
    {"name": "Bosa", "image": "https://i.pravatar.cc/150?u=1"},
    {"name": "Jasmine", "image": "https://i.pravatar.cc/150?u=2"},
    {"name": "Drake", "image": "https://i.pravatar.cc/150?u=3"},
    {"name": "SZA", "image": "https://i.pravatar.cc/150?u=4"},
  ];

  // 3. DATE GENERATOR
  List<DateTime> _generateDates() {
    DateTime today = DateTime.now();
    return List.generate(7, (index) => today.add(Duration(days: index - 3)));
  }

  void registerSkip(String trackId) {
    final f = _feedbackMap[trackId] ?? TrackFeedback(trackId: trackId);
    f.skips++;
    _feedbackMap[trackId] = f;
  }

  void registerFullPlay(String trackId) {
    final f = _feedbackMap[trackId] ?? TrackFeedback(trackId: trackId);
    f.fullPlays++;
    _feedbackMap[trackId] = f;
  }

  Future<void> _initFeed() async {
    await _feedService.loadFeed();

    if (!mounted) return;

    setState(() {});
  }


  void buildRecommendedAlbums(List<dynamic> tracks) {
    final Map<String, dynamic> albumMap = {};

    for (var track in tracks) {
      final album = track['album'];
      if (album == null) continue;

      String imageUrl = "";

      final images = album['images'];

      if (images != null && images.isNotEmpty) {
        final url = images[0]['url'];
        if (url != null && url.toString().startsWith('http')) {
          imageUrl = url;
        }
      }

      if (imageUrl.isEmpty) {
        print("❌ No valid image for ${album['name']}");
        continue;
      }

      final albumName = album['name'];
      final artistName = track['artists'][0]['name'];

      if (albumMap.containsKey(albumName)) continue;

      albumMap[albumName] = {
        "name": albumName,
        "artist": artistName,
        "image": imageUrl,
        "track": track,
      };
    }

    setState(() {
      _recommendedAlbums = albumMap.values.toList();
    });
  }
  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;

      if (_isMuted) {
        _homeYtController?.mute();
      } else {
        _homeYtController?.unMute();
      }
    });
  }

  @override
  void initState() {
    super.initState();

    _initAudio();

    _currentName = widget.userName;
    _activeProfilePicture = widget.userImage;
    _feedService = FeedService([]);
    dynamicDates = _generateDates();
    _initSpotifyData();

    _playerA.setVolume(1.0);
    _playerB.setVolume(1.0);


    // 🎛 Animation controllers
    _controllerA = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _controllerB = AnimationController(vsync: this, duration: const Duration(seconds: 3));

    // DECK A TRACKER
    _playerA.positionStream.listen((position) {
      final total = _playerA.duration ?? const Duration(seconds: 1);
      if (mounted) {
        setState(() {
          _progressA = position.inMilliseconds / total.inMilliseconds;
        });
      }
    });

    // DECK B TRACKER
    _playerB.positionStream.listen((position) {
      final total = _playerB.duration ?? const Duration(seconds: 1);
      if (mounted) {
        setState(() {
          _progressB = position.inMilliseconds / total.inMilliseconds;
        });
      }
    });

    // 🔥 NOW this will actually work
    _studioYtController?.addListener(() {
      if (_studioYtController!.value.isPlaying) {
        if (_studioYtController!.value.metaData.duration.inMilliseconds > 0) {
          setState(() {
            double progress =
                _studioYtController!.value.position.inMilliseconds /
                    _studioYtController!.value.metaData.duration.inMilliseconds;

            if (_deckATrack != null && _deckATrack!['preview_url'] == null) {
              _progressA = progress;
            }
            if (_deckBTrack != null && _deckBTrack!['preview_url'] == null) {
              _progressB = progress;
            }
          });
        }
      }
    });
  }
  void _playYoutubeSafely() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_homeYtController != null &&
          _homeYtController!.value.isReady) {
        _homeYtController!.play();
      }
    });
  }
  Future<void> _initAudio() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
  }

  Future<void> _initSpotifyData() async {
    final prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('spotifyToken');

    if (token != null) {
      // Change this from getRecentTracks(token) to:
      _fetchDashboardData(token);
    } else {
      print("No Spotify token found in memory.");
    }
  }
  Future<void> _launchSpotify() async {
    try {
      // This assumes you are using the spotify_sdk package
      // Replace 'YOUR_CLIENT_ID' and 'YOUR_REDIRECT_URI' with your dashboard values
      var accessToken = await SpotifySdk.getAccessToken(
        clientId: "fd332ea03dff4388b4c6ef8f9c94274a",
        redirectUrl: "bsideapp://auth",
        scope: "app-remote-control,user-modify-playback-state,playlist-read-private,user-top-read,user-read-recently-played",
      );

      if (accessToken != null) {
        // Save it so fetchDashboardData can use it
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('spotifyToken', accessToken);

        // Now that we have a fresh token, run the fetch again
        await _fetchDashboardData(accessToken);
      }
    } catch (e) {
      print("Spotify Auth Error: $e");
      setState(() => _isLoading = false);
    }
  }
  Future<void> getRecentTracks(String accessToken) async {
    try {
      final response = await http.get(
        // --- I CHANGED THIS TO THE REAL SPOTIFY ADDRESS ---
        Uri.parse('https://api.spotify.com/v1/me/player/recently-played'),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        var data = json.decode(response.body);
        List<dynamic> newTracks = data['items'];

        if (!mounted) return;

        setState(() {
          _spotifyTracks = newTracks;
          _isLoadingMusic = false;
        });
        print("SUCCESS: Found ${newTracks.length} tracks from the REAL Spotify API.");
      } else {
        print("SPOTIFY ERROR: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      if (!mounted) return;
      print("CONNECTION ERROR: $e");
      setState(() => _isLoadingMusic = false);
    }
  }
  // NEW METHODS GO HERE:
  Future<void> _fetchDashboardData(String token) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _isLoadingMusic = true;
    });

    try {
      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      // ----------------------------
      // 1. FETCH RECENT + ARTISTS
      // ----------------------------
      final recentRes = await http.get(
        Uri.parse(
          'https://api.spotify.com/v1/me/player/recently-played?limit=20',
        ),
        headers: headers,
      );

      final artistsRes = await http.get(
        Uri.parse('https://api.spotify.com/v1/me/top/artists?limit=20'),
        headers: headers,
      );

      if (recentRes.statusCode == 401) {
        await _launchSpotify();
        return;
      }

      if (recentRes.statusCode != 200 || artistsRes.statusCode != 200) {
        print("Spotify API error");
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final recentData = json.decode(recentRes.body);
      final artistsData = json.decode(artistsRes.body);

      final List<dynamic> recentItems = recentData['items'] ?? [];
      final List<dynamic> topArtistsItems = artistsData['items'] ?? [];

      // ----------------------------
      // 2. RECOMMENDATION ENGINE
      // ----------------------------
      List<dynamic> recTracks = [];

      if (topArtistsItems.length >= 2) {
        final seedArtists =
        topArtistsItems.take(3).map((a) => a['id']).join(',');

        if (recTracks.isEmpty && recentItems.isNotEmpty) {
          recTracks = recentItems.map((e) => e['track']).toList();
        }

        final recsRes = await http.get(
          Uri.parse(
            'https://api.spotify.com/v1/recommendations'
                '?seed_artists=$seedArtists&limit=20',
          ),
          headers: headers,
        );

        if (recsRes.statusCode == 200) {
          recTracks = json.decode(recsRes.body)['tracks'] ?? [];
        }
      }

      // ----------------------------
      // 3. BUILD ALBUM-BASED VIBES
      // ----------------------------
      buildRecommendedAlbums(recTracks);

      // ----------------------------
      // 4. INSTANT UI UPDATE
      // ----------------------------
      if (mounted) {
        setState(() {
          _recentTracks = recentItems;
          _topArtists = topArtistsItems;
          _recommendedTracks = recTracks;

          _isLoading = false;
          _isLoadingMusic = false;
        });
      }

      // ----------------------------
      // 5. VIBE ENGINE (BACKGROUND VIDEO)
      // ----------------------------
      if (recentItems.isNotEmpty) {
        final topTrack = recentItems[0]['track'];
        final String newTrackId = topTrack['id'];

        final videoId = await getVideoIdCached(
          topTrack['name'],
          topTrack['artists'][0]['name'],
        );

        print("VIDEO ID: $videoId"); // 👈 RIGHT HERE

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            // 🔥 ONLY REGISTER SKIP IF REAL TRANSITION
            if (_currentTrackId != null &&
                _currentTrackId != newTrackId) {
              registerSkip(_currentTrackId!);
            }

            _currentTrackId = newTrackId;

            _initYoutubePlayer(videoId);
          }
        });
      }

    } catch (e) {
      print("Dashboard Fetch Error: $e");

      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMusic = false;
        });
      }
    }
  }
// Ensure this helper is present to bridge the Spotify data to the YouTube Player
  Future<void> _updateYouTubeMood(String title, String artist) async {
    try {
      final videoId = await getVideoIdCached(title, artist);

      if (_homeYtController == null) {
        _initYoutubePlayer(videoId);
      } else {
        _homeYtController!.load(videoId); // 🔥 correct behavior
      }
    } catch (e) {
      print("YouTube Mood Sync Error: $e");
    }
  }
  double _scoreTrack(String title, String query, String artist, String channel) {
    int score = 0;

    final t = title.toLowerCase();
    final q = query.toLowerCase();
    final a = artist.toLowerCase();
    final c = channel.toLowerCase();

    // match song intent
    if (t.contains(q)) score += 5;

    // VERY important: artist match (but not required)
    if (t.contains(a) || c.contains(a)) score += 8;

    // official content boost (soft signal, not filter)
    if (t.contains("official")) score += 3;

    // weak penalties (don’t block, just lower rank)
    if (t.contains("reaction")) score -= 4;
    if (t.contains("cover")) score -= 3;

    return score.toDouble();
  }
  Future<String> _getDynamicVideoId(String songTitle, String artist) async {
    try {
      final youtubeDataApi = YoutubeDataApi();

      final songLower = songTitle.toLowerCase();
      final artistLower = artist.toLowerCase();

      String query = "$artist $songTitle official music video";

      List results = await youtubeDataApi.fetchSearchVideo(query);

      String? bestVideoId;
      int bestScore = -1;

      for (var item in results) {
        final videoId = item.videoId;
        final title = (item.title ?? "").toLowerCase();

        if (videoId == null || videoId.length != 11) continue;

        // ❌ skip bad content
        if (title.contains("reaction") ||
            title.contains("cover") ||
            title.contains("lyrics") ||
            title.contains("tiktok") ||
            title.contains("audio") ||
            title.contains("playlist")) {
          continue;
        }

        int score = 0;

        // ✅ artist match
        if (title.contains(artistLower)) score += 5;

        // ✅ song match
        if (title.contains(songLower)) score += 5;

        // ✅ official boost
        if (title.contains("official")) score += 3;

        // pick best scoring result
        if (score > bestScore) {
          bestScore = score;
          bestVideoId = videoId;
        }
      }

      return bestVideoId ?? "dQw4w9WgXcQ";
    } catch (e) {
      print("YouTube Search Error: $e");
      return "dQw4w9WgXcQ";
    }
  }
  void _initYoutubePlayer(String videoId) {
    _homeYtController?.dispose();

    _isVideoReady = false;

    _homeYtController = yt.YoutubePlayerController(
      initialVideoId: videoId,
      flags: yt.YoutubePlayerFlags(
        autoPlay: false,
        mute: false,
        loop: false,
        forceHD: false,
        enableCaption: false,
        useHybridComposition: true,
      ),
    );

    _homeYtController!.addListener(() {
      final v = _homeYtController!.value;

      if (v.isReady && !_isVideoReady) {
        _isVideoReady = true;
      }
    });

    setState(() {});
  }
  Future<String> getVideoIdCached(String title, String artist) async {
    final key = "$artist-$title".toLowerCase();

    if (_videoCache.containsKey(key)) {
      return _videoCache[key]!;
    }

    final id = await _getDynamicVideoId(title, artist); // ✅ FIX HERE

    _videoCache[key] = id;

    return id;
  }
  Future<void> _updateVibePalette(String imageUrl) async {
    // 1. Fetch the palette from the network image
    final PaletteGenerator palette = await PaletteGenerator.fromImageProvider(
      NetworkImage(imageUrl),
      // We limit the size to keep it snappy
      maximumColorCount: 10,
    );

    if (mounted) {
      setState(() {
        // 2. Pick the 'Vibrant' color, or fall back to 'Dominant' if vibrant fails
        _vibeColor = palette.vibrantColor?.color
            ?? palette.dominantColor?.color
            ?? const Color(0xFFFF4500);

        // 3. Pick a lighter muted color for the text/subtitles
        _vibeAccent = palette.lightMutedColor?.color ?? Colors.white70;
      });
    }
  }
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile != null) {
        final File file = File(pickedFile.path);

        // 1. SAVE to permanent memory so it stays after a restart
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userImage', pickedFile.path);

        // 2. UPDATE the "Live" variable
        setState(() {
          _activeProfilePicture = file;
        });

        print("Profile picture updated and saved!");
      }
    } catch (e) {
      print("Error picking image: $e");
    }
  }
  @override
  void dispose() {
    _playerA.dispose();
    _playerB.dispose();
    _controllerA.dispose();
    _controllerB.dispose();
    super.dispose();
  }

  // --- ADD YOUR FORMATTER HERE ---
  String _formatDate(DateTime date, bool isDay) {
    final months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];
    return isDay ? date.day.toString().padLeft(2, '0') : months[date.month - 1];
  }

  final TextEditingController _titleController = TextEditingController();

  final TextEditingController _noteController = TextEditingController();



  // NEW LOGIC: JOURNAL vs THOUGHTS

  String _logType = "Journal";



  final List<String> dates = ["21 MAR", "22 MAR", "23 MAR", "24 MAR", "25 MAR", "26 MAR"];



  // Separate data structures for the new routing logic
  late FeedService _feedService;
  final List<FeedPost> myJournals = [];
  final List<FeedPost> communityThoughts = [];



  void _saveNewLog() {
    if (_noteController.text.isEmpty && _selectedPostImage == null) {
      return;
    }

    setState(() {
      final DateTime now = DateTime.now();

      if (_logType == "Journal") {
        myJournals.insert(
          0,
          FeedPost(
            user: widget.userName,
            subject: _titleController.text, // ✅ FIX
            note: _noteController.text,
            image: widget.userImage?.path ?? "assets/default_avatar.png",
            postImage: _selectedPostImage?.path,
            timestamp: now,
            type: "journal",
            likeCount: 0,
            isLiked: false,
          ),
        );

        _currentIndex = 3;
      } else {
        _feedService.addPost(
          FeedPost(
            user: widget.userName,
            subject: _titleController.text, // ✅ FIX here too
            note: _noteController.text,
            image: widget.userImage?.path ?? "assets/default_avatar.png",
            postImage: _selectedPostImage?.path,
            timestamp: now,
            type: "thought",
            likeCount: 0,
            isLiked: false,
          ),
        );

        _currentIndex = 1;
      }

      // reset
      _titleController.clear();
      _noteController.clear();
      _selectedPostImage = null;
    });

    Navigator.pop(context);
  }
// 1. The Picker Logic
  void _showSongPicker(String deckName) async {
    final selectedTrack = await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D0D0D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: _recommendedAlbums.length,
          itemBuilder: (context, index) {
            final track = _recommendedAlbums[index];

            return ListTile(
              leading: Image.network(
                track['image'] ?? "",
                width: 50,
                height: 50,
                fit: BoxFit.cover,
              ),
              title: Text(
                track['name'] ?? "Unknown",
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                track['artist'] ?? "",
                style: const TextStyle(color: Colors.white24),
              ),
              onTap: () {
                print("TRACK DATA: $track");
                print("PREVIEW URL: ${track['preview_url']}");
                Navigator.pop(context, track); // ✅ THIS IS THE KEY
              },
            );
          },
        );
      },
    );

    if (selectedTrack != null) {
      setState(() {
        final deck = deckName.toUpperCase();

        if (deck == "DECK A") {
          _deckATrack = selectedTrack;
          _loadDeckA(selectedTrack);
        } else if (deck == "DECK B") {
          _deckBTrack = selectedTrack;
          _loadDeckB(selectedTrack);
        }
      });
    }
  }
  // 2. The Song List Item
  Widget _songTile(dynamic track, String deck) {
    return ListTile(
      leading: const Icon(Icons.album, color: Colors.white24),
      title: Text(
        track['name'] ?? "Unknown",
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        track['artists']?[0]?['name'] ?? "Unknown",
        style: const TextStyle(fontSize: 12, color: Colors.white38),
      ),
      onTap: () {
        Navigator.pop(context, track); // 🔥 THIS IS THE FIX

        if (deck == "DECK A") _controllerA.repeat();
        if (deck == "DECK B") _controllerB.repeat();
      },
    );
  }

  // 3. The Studio Tab UI
  Widget _buildStudioSection() {
    return Column(
      children: [
        const SizedBox(height: 40),
        const Text("BSIDE STUDIO", style: TextStyle(letterSpacing: 4, fontWeight: FontWeight.w900, color: Colors.white24)),
        Expanded(
          child: Row(
            children: [
              _buildTurntable("DECK A", const Color(0xFFFF4500), _controllerA),
              Container(width: 1, color: Colors.white10),
              _buildTurntable("DECK B", const Color(0xFF1DB954), _controllerB),
            ],
          ),
        ),
        _buildMixerControls(),
      ],
    );
  }

  // 4. The Turntable UI Helper
  Widget _buildTurntable(
      String deckName,
      Color color,
      AnimationController controller,
      ) {
    final track = deckName == "DECK A" ? _deckATrack : _deckBTrack;
    final progress = deckName == "DECK A" ? _progressA : _progressB;

    String displayLabel = track != null ? (track['name'] ?? "Unknown Track") : deckName;

    // 🖼️ FIX: Use the exact key from _showSongPicker
    String imageUrl = track?['image'] ?? "";

    ImageProvider imageProvider;
    if (imageUrl.isNotEmpty && imageUrl.startsWith("http")) {
      imageProvider = NetworkImage(imageUrl);
    } else {
      imageProvider = const AssetImage("assets/placeholder.png");
    }

    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              displayLabel.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: track != null ? color : Colors.white24,
                letterSpacing: 1.2,
              ),
            ),
          ),

          const SizedBox(height: 20),

          // 🎧 VINYL + ROTATION
          GestureDetector(
            onPanUpdate: (details) {
              final delta = details.delta.dx;
              if (deckName == "DECK A") {
                _controllerA.value += delta * 0.002;
              } else {
                _controllerB.value += delta * 0.002;
              }
            },
            onPanEnd: (_) {
              if (_playerA.playing || _playerB.playing) {
                controller.repeat();
              }
            },
            child: RotationTransition(
              turns: controller,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
                  border: Border.all(color: Colors.white10, width: 3),
                ),
                child: Center(
                  child: Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          // 🎚️ WAVEFORM PROGRESS BARS
          Container(
            height: 35,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: List.generate(30, (i) {
                bool isPlayed = (i / 30) <= progress;
                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    height: (i % 5 + 1) * 5.0,
                    color: isPlayed ? color : Colors.white10,
                  ),
                );
              }),
            ),
          ),

          const SizedBox(height: 25),

          ElevatedButton(
            onPressed: () => _showSongPicker(deckName),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white10,
              shape: const StadiumBorder(),
            ),
            child: const Text("LOAD", style: TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }
  // 5. The Play/Stop Controls
  Widget _buildMixerControls() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      child: Column(
        children: [
          // 🎚 Crossfader
          Slider(
            value: _crossfader,
            onChanged: (value) {
              setState(() {
                _crossfader = value;
                // 🎧 Blend volumes between decks
                _playerA.setVolume(1 - value);
                _playerB.setVolume(value);
                // If YouTube is playing, you might want to map this to its volume too
                _studioYtController?.setVolume(((value) * 100).toInt());
              });
            },
            activeColor: Colors.white,
            inactiveColor: Colors.white10,
          ),

          const SizedBox(height: 10),

          // 🎛 Transport controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // REWIND / RESET BUTTON
              IconButton(
                icon: const Icon(Icons.replay_rounded, color: Colors.white, size: 30),
                onPressed: () {
                  _playerA.seek(Duration.zero);
                  _playerB.seek(Duration.zero);
                  _studioYtController?.seekTo(Duration.zero);
                },
              ),

              const SizedBox(width: 20),

              // MAIN PLAY/PAUSE BUTTON
              IconButton(
                iconSize: 80, // Made this larger as it's the main control
                icon: Icon(
                  // Check if ANY source is currently playing
                  (_playerA.playing || _playerB.playing || (_studioYtController?.value.isPlaying ?? false))
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: Colors.white,
                ),
                onPressed: () {
                  if (_playerA.playing || _playerB.playing || (_studioYtController?.value.isPlaying ?? false)) {
                    // PAUSE EVERYTHING
                    _playerA.pause();
                    _playerB.pause();
                    _studioYtController?.pause();
                    _controllerA.stop();
                    _controllerB.stop();
                    setState(() {});
                  } else {
                    // START EVERYTHING
                    _handleGlobalPlay();
                  }
                },
              ),

              const SizedBox(width: 20),

              // SYNC BUTTON
              IconButton(
                icon: const Icon(Icons.sync, color: Colors.cyanAccent),
                onPressed: () {
                  print("Syncing Decks...");
                  // Future: Add beat-matching logic here
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
  void _handleGlobalPlay() {
    setState(() {
      // Check if Deck A has a Spotify track loaded and play it
      if (_playerA.processingState != audio.ProcessingState.idle) {
        _playerA.play();
      }

      // Check if Deck B has a Spotify track loaded and play it
      if (_playerB.processingState != audio.ProcessingState.idle) {
        _playerB.play();
      }

      // Also trigger the YouTube controller in case that's the active source
      if (_homeYtController != null) {
        _homeYtController!.play();
      }

      // Start both vinyl animations
      _controllerA.repeat();
      _controllerB.repeat();
    });
  }
  Future<void> _loadDeckA(dynamic track) async {
    try {
      const url = "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3";

      print("LOADING DECK A");

      await _playerA.stop();
      await _playerA.setVolume(1.0);
      await _playerA.setUrl(url);
      await _playerA.load(); // 🔥 important
      await _playerA.play();

      _controllerA.repeat();

      print("AUDIO WORKING A");
    } catch (e) {
      print("ERROR A: $e");
    }
  }
  Future<void> _loadDeckB(dynamic track) async {
    try {
      const url = "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3";

      print("LOADING DECK B");

      await _playerB.stop();
      await _playerB.setVolume(1.0);
      await _playerB.setUrl(url);
      await _playerB.load(); // 🔥 important
      await _playerB.play();

      _controllerB.repeat();

      print("AUDIO WORKING A");
    } catch (e) {
      print("ERROR A: $e");
    }
  }

  Widget _typeToggle(String label, IconData icon, StateSetter setModalState) {

    bool isSel = _logType == label;

    return Expanded(

      child: GestureDetector(

        onTap: () => setModalState(() => _logType = label),

        child: Container(

          padding: const EdgeInsets.all(15),

          decoration: BoxDecoration(color: isSel ? Colors.white : Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(15)),

          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [

            Icon(icon, size: 16, color: isSel ? Colors.black : Colors.white24),

            const SizedBox(width: 8),

            Text(label, style: TextStyle(color: isSel ? Colors.black : Colors.white24, fontWeight: FontWeight.bold, fontSize: 12)),

          ]),

        ),

      ),

    );

  }
  void _initHomeYoutube(String videoId) {
    _homeYtController?.dispose();

    _homeYtController = yt.YoutubePlayerController(
      initialVideoId: videoId,
      flags: yt.YoutubePlayerFlags(
        autoPlay: true,
        mute: _isMuted,
        loop: true,
      ),
    );
  }

  void _initStudioYoutube(String videoId) {
    _studioYtController?.dispose();

    _studioYtController = yt.YoutubePlayerController(
      initialVideoId: videoId,
      flags: const yt.YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        loop: false,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        toolbarHeight: 80,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: Image.asset(
          'assets/bsidelogo.png',
          height: 35,
          fit: BoxFit.contain,
        ),
        actions: [
          // 1. THE NOTIFICATION BELL (Fixed)
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none_rounded, color: Colors.white, size: 24),
                onPressed: () => _showNotifications(),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(color: Color(0xFFFF4500), shape: BoxShape.circle),
                ),
              ),
            ],
          ),

          // 2. THE SETTINGS GEAR
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white38),
            onPressed: () => _showSettingsMenu(),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          _buildHome(), // <--- WE WILL PUT THE PHOTO LOGIC INSIDE THIS FUNCTION
          _buildLiveFeed(),
          _buildStudioSection(),
          _buildLogsTab()
        ],
      ),

      floatingActionButton: FloatingActionButton(
          backgroundColor: const Color(0xFFFF4500),
          onPressed: _showAddModal,
          child: const Icon(Icons.add, color: Colors.white)
      ),

        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,

          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });

            if (index == 0) {
              // 🏠 HOME TAB → play safely ONCE
              _playYoutubeSafely();

              _playerA.play();
              _playerB.play();
            } else {
              // 🚫 LEAVE HOME → pause only (NO reset, NO seek)
              _homeYtController?.pause();

              _playerA.pause();
              _playerB.pause();
              _studioYtController?.pause();
            }
          },

          backgroundColor: Colors.black,
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white24,
          type: BottomNavigationBarType.fixed,

          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.grid_view_rounded),
              label: "HOME",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.blur_on_rounded),
              label: "FEED",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.mic_none_rounded),
              label: "STUDIO",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notes_rounded),
              label: "LOGS",
            ),
          ],
        ),
    );
  }




  // --- 1. HOME ---

  Widget _buildHome() {
    // 1. LOADING STATE
    // Shows a clean spinner while fetching Spotify/YouTube data
    if (_isLoading) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFF4500),
            strokeWidth: 2,
          ),
        ),
      );
    }

    // 2. SESSION EXPIRED / EMPTY DATA GATE
    // If the token is dead, the lists will be empty. We show a reconnect button
    // instead of a "ghost" UI with empty headers.
    if (_recentTracks.isEmpty) {
      return Container(
        color: Colors.black,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sync_problem_rounded, color: Colors.white10, size: 60),
            const SizedBox(height: 20),
            const Text(
              "SESSION EXPIRED",
              style: TextStyle(
                  color: Colors.white24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  fontSize: 12
              ),
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1DB954), // Spotify Green
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
              onPressed: _launchSpotify, // Triggers your auth flow again
              child: const Text("RECONNECT SPOTIFY", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11)),
            ),
          ],
        ),
      );
    }

    // 3. MAIN DASHBOARD CONTENT
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // HEADER & TOP ARTISTS
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                _buildWelcomeHeader(),
                const SizedBox(height: 30),

                const Text(
                    "TOP ARTISTS / ALL TIME",
                    style: TextStyle(
                        color: Colors.white24, // Increased visibility from white12
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                        letterSpacing: 2
                    )
                ),
                const SizedBox(height: 15),

                // Horizontal Artists List
                SizedBox(
                  height: 110,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _topArtists.length,
                    itemBuilder: (context, index) {
                      final artist = _topArtists[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 35,
                              backgroundColor: Colors.white10,
                              backgroundImage: NetworkImage(artist['images'][0]['url']),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: 70,
                              child: Text(
                                artist['name'].toString().toUpperCase(),
                                style: const TextStyle(color: Colors.white38, fontSize: 8, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        // DYNAMIC YOUTUBE MOOD CARD
        SliverToBoxAdapter(
          child: _recentTracks.isNotEmpty
              ? _buildMainMoodCard(_recentTracks[0])
              : const SizedBox(),
        ),

        // RECOMMENDATIONS
        // 1. RECOMMENDATIONS (REMAINING AS IS)
        // 1. RECOMMENDED TRACKS
        _buildSectionHeader("RECOMMENDED FOR YOU"),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildTrackRow(_recommendedTracks[index]),
              childCount: _recommendedTracks.length,
            ),
          ),
        ),

// 2. RECOMMENDED ALBUMS
        _buildSectionHeader("RECOMMENDED VIBES"),
        SliverToBoxAdapter(
          child: SizedBox(
            height: 280,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),

              itemCount: _recommendedAlbums.length, // ✅ FIX

              itemBuilder: (context, index) {
                final item = _recommendedAlbums[index];
                return _buildVibeCard(item);
              },
            ),
          ),
        ),

// Bottom Spacer to prevent the Floating Action Button from hiding the last item
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
  Widget _buildVibeCard(dynamic item) {
    String title = item['name'] ?? "VIBE MIX";

    // ✅ FIX: use the correct key
    final imageUrl = item['image'];

    ImageProvider imageProvider;

    if (imageUrl != null &&
        imageUrl.toString().isNotEmpty &&
        imageUrl.toString().startsWith('http')) {
      imageProvider = NetworkImage(imageUrl);
    } else {
      imageProvider = const AssetImage('assets/placeholder.png');
    }

    return Container(
      width: 200,
      margin: const EdgeInsets.only(right: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                image: DecorationImage(
                  image: imageProvider, // ✅ safe now
                  fit: BoxFit.cover,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  )
                ],
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(25),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.8),
                      Colors.transparent
                    ],
                  ),
                ),
                padding: const EdgeInsets.all(15),
                alignment: Alignment.bottomLeft,
                child: const Icon(
                  Icons.play_circle_fill,
                  color: Color(0xFFFF4500),
                  size: 40,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
              letterSpacing: -0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Text(
            "CURATED FOR YOUR CURRENT FREQUENCY",
            style: TextStyle(
              color: Colors.white24,
              fontWeight: FontWeight.bold,
              fontSize: 8,
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildAlbumRow(dynamic album) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 120,   // 🔥 REQUIRED
              height: 120,  // 🔥 REQUIRED
              child: album['image'] != null &&
                  album['image'].toString().isNotEmpty
                  ? Image.network(
                album['image'],
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    color: Colors.grey[900],
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                },
                errorBuilder: (_, __, ___) {
                  return Container(
                    color: Colors.grey[900],
                    child: const Icon(Icons.music_note, color: Colors.white),
                  );
                },
              )
                  : Container(
                color: Colors.grey[900],
                child: const Icon(Icons.music_note, color: Colors.white),
              ),
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  album['name'].toString().toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                Text(
                  album['artist'] ?? "Unknown Artist",
                  style: const TextStyle(
                    color: Color(0xFFFF4500),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          const Icon(
            Icons.add_circle_outline_rounded,
            color: Colors.white10,
            size: 20,
          ),
        ],
      ),
    );
  }
  Widget _buildMainMoodCard(dynamic item) {
    if (item == null) return const SizedBox();

    final track = item.containsKey('track') ? item['track'] : item;

    final String albumArt =
        track['album']['images'][0]['url'] ?? "";

    final String trackName =
        track['name']?.toString().toUpperCase() ?? "UNKNOWN TRACK";

    final String artistName =
        track['artists'][0]['name']?.toString().toUpperCase() ??
            "UNKNOWN ARTIST";

    if (_lastPaletteUrl != albumArt) {
      _lastPaletteUrl = albumArt;
      _updateVibePalette(albumArt);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "CURRENT FREQUENCY",
            style: TextStyle(
              color: Colors.white24,
              fontWeight: FontWeight.w900,
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 12),

          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: Colors.black,
            ),
            clipBehavior: Clip.antiAlias,

            child: Stack(
              children: [

                // 🎨 LAYER 1: FALLBACK ART
                Positioned.fill(
                  child: AnimatedOpacity(
                    opacity: _isVideoReady ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 500),
                    child: Image.network(
                      albumArt,
                      fit: BoxFit.cover,
                      color: Colors.black.withOpacity(0.4),
                      colorBlendMode: BlendMode.darken,
                    ),
                  ),
                ),

                // 🎥 LAYER 2: VIDEO
                if (_homeYtController != null)
                  Positioned.fill(
                    child: AnimatedOpacity(
                      opacity: _isVideoReady ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 1200),
                      child: IgnorePointer(
                        ignoring: true,
                        child: FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(
                            width: MediaQuery.of(context).size.width,
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: yt.YoutubePlayer(
                                key: ValueKey(_homeYtController!.initialVideoId),
                                controller: _homeYtController!,
                                showVideoProgressIndicator: true,
                                bufferIndicator: const SizedBox.shrink(),
                                actionsPadding: EdgeInsets.zero,

                                  onReady: () {
                                    _homeYtController!.play();
                                  }

                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                // 🌫 LAYER 3: GRADIENT OVERLAY
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.85),
                        ],
                      ),
                    ),
                  ),
                ),

                // 🔊 LAYER 4: MUTE BUTTON (NEW)
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: AnimatedOpacity(
                    opacity: _homeYtController == null ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 300),
                    child: FloatingActionButton(
                      mini: true,
                      backgroundColor: Colors.black.withOpacity(0.6),
                      onPressed: _toggleMute,
                      child: Icon(
                        _isMuted ? Icons.volume_off : Icons.volume_up,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                // 📝 LAYER 5: TEXT INFO
                Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Text(
                        trackName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      Row(
                        children: [
                          Text(
                            artistName,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            "VIBE SECURED",
                            style: TextStyle(
                              color: _vibeColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 9,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildSectionHeader(String title) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 15),
        child: Text(
          title,
          style: const TextStyle(color: Colors.white12, fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 2),
        ),
      ),
    );
  }

  Widget _buildTrackRow(dynamic track) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: Image.network(
                track['album']['images'][0]['url'],
                width: 50, height: 50, fit: BoxFit.cover
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track['name'].toString().toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: -0.5),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
                Text(
                  track['artists'][0]['name'].toString().toUpperCase(),
                  style: const TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const Icon(Icons.keyboard_arrow_right, color: Colors.white10, size: 18),
        ],
      ),
    );
  }
  List<Widget> _buildPersonalSpace() {

    return [

      SliverToBoxAdapter(child: SizedBox(height: 220, child: PageView(controller: PageController(viewportFraction: 0.88), children: [_heroSlide("NIGHTS", "FRANK OCEAN", const Color(0xFFFF4500)), _heroSlide("LOCATION", "KHALID", Colors.blueAccent)]))),

      // Your Journal snippets showing up in Personal Home

      if (myJournals.isNotEmpty)

        SliverPadding(

          padding: const EdgeInsets.symmetric(horizontal: 20),

          sliver: SliverToBoxAdapter(

            child: Container(

              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(25)),

              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                const Text("LATEST JOURNAL", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white24)),

                const SizedBox(height: 10),

                Text(myJournals.first.note, style: const TextStyle(fontSize: 14, height: 1.4)),

              ]),

            ),

          ),

        ),

      SliverPadding(padding: const EdgeInsets.all(20), sliver: SliverToBoxAdapter(child: _moodPanel("YOUR VIBE", "70% Melancholic", const Color(0xFFC0F05D)))),

      SliverPadding(padding: const EdgeInsets.symmetric(horizontal: 20), sliver: SliverMasonryGrid.count(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childCount: 4, itemBuilder: (context, i) => _moodBoardTile(["SZA", "Frank", "Travis", "Tame"][i], i))),

    ];

  }



  List<Widget> _buildCommunitySpace() {

    return [

      SliverToBoxAdapter(child: _friendToggleStrip()),

      const SliverPadding(padding: EdgeInsets.only(top: 25)),

      SliverPadding(

        padding: const EdgeInsets.symmetric(horizontal: 20),

        sliver: SliverMasonryGrid.count(

          crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12,

          childCount: communityThoughts.length + 2,

          itemBuilder: (context, i) {

            return _communityNoteTile(
              communityThoughts[i].user,
              communityThoughts[i].note,
              "Just now", // or replace with formatted timestamp later
              const Color(0xFFFF4500).withOpacity(0.1),
            );

            return _communityNoteTile("Friend", "Vibing to the new mix.", "14h left", Colors.white12);

          },

        ),

      ),

    ];

  }
  Widget _buildWelcomeHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // 1. WELCOME TEXT
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "HELLO, ${(_currentName ?? "USER").toUpperCase()}",
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white38,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Text(
              "Welcome back.",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5
              ),
            ),
          ],
        ),

        // 2. THE PROFILE IMAGE
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white10, width: 1.5),
          ),
          child: ClipOval(
            child: SizedBox(
              width: 48,
              height: 48,
              child: _activeProfilePicture != null
                  ? Image.file(
                _activeProfilePicture!,
                key: ValueKey(_activeProfilePicture!.path + DateTime.now().millisecondsSinceEpoch.toString()),
                fit: BoxFit.cover,
              )
                  : Container(
                color: Colors.white10,
                child: const Icon(Icons.person, color: Colors.white24, size: 25),
              ),
            ),
          ),
        ),
      ],
    );
  }



  // --- 2. STUDIO ---



  // --- 3. LOGS (The Archive) ---

  Widget _buildLogsTab() {
    DateTime selectedDate = dynamicDates[_selectedDateIndex];

    List<FeedPost> filteredLogs = myJournals.where((log) {
      return log.timestamp.day == selectedDate.day &&
          log.timestamp.month == selectedDate.month &&
          log.timestamp.year == selectedDate.year;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 60, 20, 5),
          child: Text(
            "Archive",
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        ),

        _dateStrip(),

        Expanded(
          child: filteredLogs.isEmpty
              ? const Center(
            child: Text(
              "Your private journals live here.",
              style: TextStyle(color: Colors.white24),
            ),
          )
              : ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: filteredLogs.length,
            itemBuilder: (context, i) {
              final log = filteredLogs[i];

              final hasPhoto =
                  log.postImage != null && log.postImage!.isNotEmpty;

              return Container(
                margin: const EdgeInsets.only(bottom: 15),
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: const Color(0xFF0D0D0D),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.05),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// 🔥 SUBJECT (TITLE)
                    Text(
                      log.subject.isEmpty
                          ? "Daily Entry"
                          : log.subject,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFF4500),
                      ),
                    ),

                    const SizedBox(height: 10),

                    /// 🔥 BODY
                    Text(
                      log.note,
                      style: const TextStyle(
                        color: Colors.white70,
                        height: 1.4,
                      ),
                    ),

                    /// 📸 OPTIONAL IMAGE
                    if (hasPhoto)
                      Padding(
                        padding: const EdgeInsets.only(top: 15),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.file(
                            File(log.postImage!),
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),

                    const SizedBox(height: 10),

                    /// 🕒 TIME
                    Text(
                      TimeOfDay.fromDateTime(log.timestamp)
                          .format(context),
                      style: const TextStyle(
                        color: Colors.white24,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
  Widget _buildLiveFeed() {
    // 1. Filter the feed based on the selected friend
    // If "ALL" is selected (index 0), show everything.
    // Otherwise, only show posts where 'user' matches the selected friend's name.
    final filteredFeed = _feedService.filterByFriend(
      friends[_selectedFriendIndex]['name'],
      friends,
    );

    return Container(
      color: Colors.black,
      child: CustomScrollView(
        slivers: [
          // FRIENDS SELECTOR (Sticky at the top)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 60, bottom: 20),
              child: _buildFriendsHorizontalList(), // Re-use your existing friends horizontal scroll
            ),
          ),

          // THE MIXED FEED
          SliverList(
            delegate: SliverChildBuilderDelegate(
                  (context, index) {
                final post = filteredFeed[index];
                return _feedItem(post);
              },
              childCount: filteredFeed.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  Widget _feedItem(FeedPost post) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _itemHeader(post),
          const SizedBox(height: 15),

          // 1. SHOW THE THOUGHT TEXT
          if (post.note != null && post.note.toString().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                  post.note,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.4, // Adds a little breathing room between lines
                  )
              ),
            ),

          // 2. SHOW THE ATTACHED PHOTO
          if (post.postImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: post.postImage!.startsWith('http')
                  ? Image.network(
                post.postImage!,
                fit: BoxFit.cover,
              )
                  : Image.file(
                File(post.postImage!),
                fit: BoxFit.cover,
              ),
            ),

          // 3. SHOW MUSIC CONTENT (If applicable)
          if (post.type == 'music')
            _buildMusicContent(post),
        ],
      ),
    );
  }
// THE "NOW PLAYING" UI
  Widget _buildMusicContent(FeedPost post) {
    // If there's no album art, we can't show the card, so we return nothing
    if (post.postImage == null || post.postImage!.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 15),
      child: Container(
        height: 240, // Height of the "MTV style" card
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          image: DecorationImage(
            image: NetworkImage(post.postImage!),
            fit: BoxFit.cover,
          ),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [
                Colors.black.withOpacity(0.9), // Darker at the bottom for text readability
                Colors.transparent,
              ],
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "NOW LISTENING",
                style: TextStyle(
                    color: Color(0xFFFF4500),
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2
                ),
              ),
              const SizedBox(height: 5),
              Text(
                post.track ?? "Unknown Track",
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    color: Colors.white
                ),
              ),
              Text(
                post.artist ?? "Unknown Artist",
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _friendToggleStrip() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Added vertical padding
      child: Row(
        children: List.generate(friends.length, (i) {
          bool isSelected = _selectedFriendIndex == i;
          bool isAll = friends[i]['name'] == "ALL";

          return GestureDetector(
            onTap: () => setState(() => _selectedFriendIndex = i),
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // The Orange Selection Ring
                  if (isSelected)
                    Container(
                      width: 72, // Slightly larger than avatar
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFF4500), width: 2),
                      ),
                    ),
                  // The Avatar itself
                  CircleAvatar(
                    radius: 30, // Fixed size
                    backgroundColor: Colors.white10,
                    backgroundImage: !isAll ? NetworkImage(friends[i]['image']!) : null,
                    child: isAll
                        ? Text("ALL", style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white24,
                        fontWeight: FontWeight.bold, fontSize: 12))
                        : null,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
  Widget _dateStrip() {
    List<String> months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"];

    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10), // Reduced slightly
        itemCount: dynamicDates.length,
        itemBuilder: (context, i) {
          DateTime date = dynamicDates[i];
          bool isSelected = _selectedDateIndex == i;

          String dayNumber = date.day.toString().padLeft(2, '0');
          String monthName = months[date.month - 1];

          return GestureDetector(
            // THIS IS THE LINE THAT TRIGGERS THE RE-FILTERING
            onTap: () => setState(() => _selectedDateIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 75,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                // Optional: Add a subtle glow/background to the selected date
                color: isSelected ? Colors.white.withOpacity(0.03) : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayNumber,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.white24,
                      fontSize: 24, // Made slightly bigger
                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.normal,
                    ),
                  ),
                  Text(
                    monthName,
                    style: TextStyle(
                      color: isSelected ? const Color(0xFFFF4500) : Colors.white24,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  // Tiny orange dot indicator for the selected day
                  if (isSelected)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 4, height: 4,
                      decoration: const BoxDecoration(color: Color(0xFFFF4500), shape: BoxShape.circle),
                    )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  Widget _homeTabBtn(String label, bool active) { return GestureDetector(onTap: () => setState(() => _showPersonalMood = (label == "PERSONAL")), child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: active ? Colors.white : Colors.white10))); }

  Widget _moodPanel(String title, String sub, Color col) { return Container(padding: const EdgeInsets.all(25), decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(30)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 12)), const SizedBox(height: 5), Text(sub, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 24))])); }

  Widget _heroSlide(String title, String artist, Color col) { return Container(margin: const EdgeInsets.only(right: 15), padding: const EdgeInsets.all(30), decoration: BoxDecoration(color: col.withOpacity(0.1), borderRadius: BorderRadius.circular(35), border: Border.all(color: col.withOpacity(0.2))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.end, children: [Text(title, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1.5)), Text(artist, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.4), fontWeight: FontWeight.bold))])); }

  Widget _moodBoardTile(String title, int index) { return Container(height: index.isEven ? 180 : 120, decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(25)), child: Center(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)))); }

  Widget _communityNoteTile(String name, String note, String time, Color col) { return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(25)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)), const SizedBox(height: 10), Text(note, style: const TextStyle(fontSize: 13, height: 1.3)), const SizedBox(height: 15), Row(children: [Text(time, style: const TextStyle(fontSize: 9, color: Colors.white24)), const Spacer(), const HeartButton()])])); }

  Widget _statTile(String label, String main, String sub, Color col) { return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: col.withOpacity(0.1), borderRadius: BorderRadius.circular(25)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: col)), const SizedBox(height: 8), Text(main, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)), Text(sub, style: const TextStyle(fontSize: 10, color: Colors.white38))])); }

  Widget _fullFeedCard(int i) { return Container(margin: const EdgeInsets.only(bottom: 20), padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white10)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [const CircleAvatar(radius: 18, backgroundColor: Colors.white10), const SizedBox(width: 12), Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [Text("User Name", style: TextStyle(fontWeight: FontWeight.bold)), Text("12m ago", style: TextStyle(fontSize: 10, color: Colors.white24))]), const Spacer(), const HeartButton()]), const SizedBox(height: 20), const Text("Another late night frequency log.", style: TextStyle(fontSize: 14, height: 1.5))])); }

  // ... other widgets like _dateStrip or _friendToggleStrip ...

  void _showSettingsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text("SETTINGS",
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white54)),
            ),

            // 1. UPDATE PHOTO
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Colors.white),
              title: const Text("Update Profile Picture", style: TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context); // Close the bottom sheet
                await _pickImage();    // Call your image picker
              },
            ),

            // 2. SIGN OUT
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text("Sign Out", style: TextStyle(color: Colors.redAccent)),
              onTap: () async {
                // 1. Just sign out of Google—don't touch the local vault (prefs)
                await _googleSignIn.signOut();

                if (!mounted) return;

                // 2. Go back to the Registration/Login screen
                // Since we didn't call prefs.clear(), "Orobosa" is still saved!
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const RegistrationScreen()),
                      (route) => false,
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ); // End of Column
      }, // End of builder
    ); // End of showModalBottomSheet
  } // End of _showSettingsMenu
// Helper to make the Username button work
  void _showRenameDialog() {
    TextEditingController _nameController = TextEditingController(text: widget.userName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF111111),
        title: const Text("EDIT USERNAME", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
        content: TextField(
          controller: _nameController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: "Enter new username", hintStyle: TextStyle(color: Colors.white24)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
          TextButton(
              onPressed: () {
                setState(() {
                  // Note: This only updates it for the current session.
                  // To make it permanent, you'd save it to SharedPreferences or Firebase.
                });
                Navigator.pop(context);
              },
              child: const Text("SAVE", style: TextStyle(color: Color(0xFFFF4500)))
          ),
        ],
      ),
    );
  }
  void _showAddModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0D0D0D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 25, right: 25, top: 25
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  "LOG A ${_logType.toUpperCase()}",
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)
              ),
              const SizedBox(height: 5),
              Text(
                  _logType == "Journal" ? "Saved to your private archive." : "Disappears from the feed in 24hrs.",
                  style: const TextStyle(fontSize: 12, color: Colors.white24)
              ),
              const SizedBox(height: 20),

              // 1. YOUR EXISTING TOGGLES
              Row(children: [
                _typeToggle("Journal", Icons.book_rounded, setModalState),
                const SizedBox(width: 10),
                _typeToggle("Thoughts", Icons.bubble_chart_rounded, setModalState),
              ]),
              const SizedBox(height: 20),

              // 2. ENTRY TITLE (For Journaling)
              if (_logType == "Journal")
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TextField(
                    controller: _titleController,
                    decoration: InputDecoration(
                      hintText: "Entry Title",
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.05),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                ),

              // 3. MAIN TEXT FIELD
              TextField(
                controller: _noteController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: _logType == "Journal" ? "Dear diary..." : "What's the vibe right now?",
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                ),
              ),

              // 4. IMAGE PREVIEW (Shows only if an image is selected)
              if (_selectedPostImage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 15),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Image.file(_selectedPostImage!, height: 150, width: double.infinity, fit: BoxFit.cover),
                      ),
                      Positioned(
                        right: 5, top: 5,
                        child: IconButton(
                          icon: const Icon(Icons.cancel, color: Colors.white),
                          onPressed: () => setModalState(() => _selectedPostImage = null),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 15),

              // 5. ACTION BUTTONS (Photo + Post)
              Row(
                children: [
                  // Icon to add/change photo
                  IconButton(
                    icon: const Icon(Icons.add_a_photo_outlined, color: Color(0xFFFF4500)),
                    onPressed: () async {
                      await _pickImage(); // Your image picker function
                      setModalState(() {}); // Refresh the modal to show the image
                    },
                  ),
                  const Spacer(),
                  Expanded(
                    child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF4500),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.all(18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))
                        ),
                        onPressed: _saveNewLog,
                        child: Text(
                            _logType == "Journal" ? "SAVE TO LOGS" : "POST THOUGHT",
                            style: const TextStyle(fontWeight: FontWeight.w900)
                        )
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0D0D0D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("ACTIVITY",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2)),
            const SizedBox(height: 20),

            // Example of a "Like" notification
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundImage: NetworkImage("https://i.pravatar.cc/150?u=Drake"),
              ),
              title: RichText(
                text: const TextSpan(
                  style: TextStyle(color: Colors.white, fontSize: 14),
                  children: [
                    TextSpan(text: "Drake ", style: TextStyle(fontWeight: FontWeight.bold)),
                    TextSpan(text: "liked your frequency log."),
                  ],
                ),
              ),
              subtitle: const Text("2m ago", style: TextStyle(color: Colors.white24, fontSize: 12)),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
  // --- PLACE THIS INSIDE THE STATE CLASS ---
  Widget _likeButton(FeedPost post) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          icon: Icon(
            post.isLiked ? Icons.favorite : Icons.favorite_border,
            color: post.isLiked ? const Color(0xFFFF4500) : Colors.white24,
            size: 20,
          ),
          onPressed: () {
            // This is what makes the Feed Tab hearts move!
            setState(() {
              setState(() {
                context.read<FeedService>().toggleLike(post);
              });
            });
          },
        ),
        const SizedBox(height: 2),
        Text(
            "${post.likeCount}",
            style: const TextStyle(
                color: Colors.white24,
                fontSize: 10,
                fontWeight: FontWeight.bold
            )
        ),
      ],
    );
  }
  Widget _itemHeader(FeedPost post) {
    // Logic to determine if the avatar is a URL or a local file
    bool isLocalAvatar = post.image != null && !post.image.startsWith('http');

    return Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: Colors.white10,
            backgroundImage: (post.image != null && post.image.toString().isNotEmpty)
                ? (post.image.toString().startsWith('http')
                ? NetworkImage(post.image)
                : FileImage(File(post.image)))
                : const AssetImage('assets/default_avatar.png'),
        ),
        Text(
          post.user,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildFriendsHorizontalList() {
    return SizedBox(
      height: 90,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: friends.length,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        itemBuilder: (context, index) {
          bool isAll = index == 0;
          bool isSelected = _selectedFriendIndex == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedFriendIndex = index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: isSelected ? const Color(0xFFFF4500) : Colors.transparent, width: 2),
                    ),
                    child: CircleAvatar(
                      radius: 25,
                      backgroundImage: isAll ? null : NetworkImage(friends[index]['image']!),
                      child: isAll ? const Icon(Icons.all_inclusive, color: Colors.white) : null,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(friends[index]['name']!.toUpperCase(), style: TextStyle(color: isSelected ? Colors.white : Colors.white38, fontSize: 9, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("LOGOUT", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text("Are you sure you want to leave the vibe?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCEL", style: TextStyle(color: Colors.white38)),
          ),

          // --- THIS IS WHERE THE CODE GOES ---
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF4500)),
            // Inside DashboardScreen logout button:
            onPressed: () async {
              await _googleSignIn.signOut(); // Just sign out of Google

              // WE DO NOT REMOVE 'isSetupComplete' HERE.
              // This ensures the phone stays marked as "finished."

              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const RegistrationScreen()),
                    (route) => false,
              );
            },
            child: const Text("EXIT", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
  Future<void> _updateProfilePicture() async {

    final ImagePicker picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        // Make sure you have a variable named _activeProfilePicture at the top!
        _activeProfilePicture = File(pickedFile.path);
      });
    }
  }
} // <--- This is the final brace of your class




class HeartButton extends StatefulWidget {

  const HeartButton({super.key});

  @override State<HeartButton> createState() => _HeartButtonState();

}



class _HeartButtonState extends State<HeartButton> {

  bool isLiked = false;

  @override Widget build(BuildContext context) { return GestureDetector(onTap: () => setState(() => isLiked = !isLiked), child: Icon(isLiked ? Icons.favorite : Icons.favorite_border, size: 16, color: isLiked ? const Color(0xFFFF4500) : Colors.white24)); }

}

