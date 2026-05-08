import '../models/feed_post.dart';

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FeedService extends ChangeNotifier {
  final List<FeedPost> _feed;

  FeedService(this._feed);

  List<FeedPost> get feed => _feed;

  static const String _storageKey = "community_feed";

  // 📥 LOAD FEED
  Future<void> loadFeed() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);

    if (data == null) return;

    final List decoded = jsonDecode(data);

    _feed.clear();
    _feed.addAll(decoded.map((e) => FeedPost.fromJson(e)).toList());

    notifyListeners(); // 🔥 AUTO UI UPDATE
  }

  // 💾 SAVE FEED
  Future<void> _saveFeed() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = _feed.map((e) => e.toJson()).toList();

    await prefs.setString(_storageKey, jsonEncode(encoded));
  }

  // ➕ ADD POST
  Future<void> addPost(FeedPost post) async {
    _feed.insert(0, post);

    await _saveFeed();
    notifyListeners(); // 🔥 AUTO UPDATE UI
  }

  // ❤️ LIKE POST
  Future<void> toggleLike(FeedPost post) async {
    post.isLiked = !post.isLiked;
    post.likeCount += post.isLiked ? 1 : -1;

    await _saveFeed();
    notifyListeners(); // 🔥 AUTO UPDATE UI
  }

  List<FeedPost> filterByFriend(
      String? friendName,
      List<Map<String, dynamic>> friends,
      ) {
    if (friendName == null || friendName == friends[0]['name']) {
      return _feed;
    }

    return _feed.where((post) => post.user == friendName).toList();
  }
}