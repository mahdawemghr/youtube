/// One video in the catalogue, or one the user added from their phone.
class Video {
  const Video({
    required this.id,
    required this.title,
    required this.titleAr,
    required this.channelId,
    required this.category,
    required this.duration,
    required this.sources,
    required this.published,
    this.views = 0,
    this.likes = 0,
    this.description = '',
    this.credit = '',
  });

  final String id;
  final String title;
  final String titleAr;
  final String channelId;
  final String category;
  final Duration duration;

  /// Height in pixels to URL or file path. Height 0 means the only version.
  final Map<int, String> sources;
  final DateTime published;
  final int views;
  final int likes;
  final String description;

  /// Licence attribution for the footage.
  final String credit;

  List<int> get qualities => sources.keys.toList()..sort((a, b) => b.compareTo(a));

  /// The best version no taller than [preferred]; the smallest if all are.
  int qualityFor(int preferred) =>
      qualities.firstWhere((q) => q <= preferred, orElse: () => qualities.last);

  String titleIn(String language) => language == 'ar' ? titleAr : title;
}

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.about,
    required this.color,
    this.subscribers = 0,
  });

  final String id;
  final String name;
  final String about;
  final int color;
  final int subscribers;
}

class SeedComment {
  const SeedComment(this.author, this.body, this.hoursAgo, this.likes);
  final String author;
  final String body;
  final int hoursAgo;
  final int likes;
}
