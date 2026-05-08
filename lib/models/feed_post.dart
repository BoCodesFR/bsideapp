class FeedPost {
  final String user;
  final String subject;
  final String note;
  final String image;
  final String? postImage;
  final DateTime timestamp;

  final String type; // 'text' | 'music'
  final String? artist;
  final String? track; // ✅ ADDED (fixes your error)

  bool isLiked;
  int likeCount;

  FeedPost({
    required this.user,
    required this.subject,
    required this.note,
    required this.image,
    this.postImage,
    required this.timestamp,
    this.type = 'text',
    this.artist,
    this.track, // ✅ ADDED
    this.isLiked = false,
    this.likeCount = 0,
  });

  factory FeedPost.fromJson(Map<String, dynamic> json) {
    return FeedPost(
      user: json['user'],
      subject: json['subject'],
      note: json['note'],
      image: json['image'],
      postImage: json['postImage'],
      artist: json['artist'],
      track: json['track'],
      timestamp: DateTime.parse(json['timestamp']),
      type: json['type'] ?? 'text',
      isLiked: json['isLiked'] ?? false,
      likeCount: json['likeCount'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user': user,
      'subject': subject,
      'note': note,
      'image': image,
      'postImage': postImage,
      'artist': artist,
      'track': track,
      'timestamp': timestamp.toIso8601String(),
      'type': type,
      'isLiked': isLiked,
      'likeCount': likeCount,
    };
  }
}