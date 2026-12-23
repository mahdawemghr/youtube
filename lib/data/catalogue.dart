import 'models.dart';

/// The invented catalogue: channels, counts and comments are fake. The footage
/// is Blender Foundation open film work, streamed from public hosts.
const channels = [
  Channel(id: 'opencinema', name: 'Open Cinema', about: 'Short films with open licences.', color: 0xFF7C5CFC, subscribers: 214000),
  Channel(id: 'meadow', name: 'Meadow Toons', about: 'Animation for slow afternoons.', color: 0xFF3FA34D, subscribers: 98300),
  Channel(id: 'framelab', name: 'Frame Lab', about: 'Test clips in several resolutions.', color: 0xFFE4572E, subscribers: 12800),
];

const uploadsChannelId = 'uploads';

const categories = ['All', 'Films', 'Animation', 'Trailers', 'Clips', 'My uploads'];

const _bunny = 'Big Buck Bunny © Blender Foundation, www.bigbuckbunny.org. CC BY 3.0.';
const _sintel = 'Sintel © Blender Foundation, durian.blender.org. CC BY 3.0.';
const _steel = 'Tears of Steel © Blender Foundation, mango.blender.org. CC BY 3.0.';

String _clip(String film, String prefix, int q) =>
    'https://test-videos.co.uk/vids/$film/mp4/h264/$q/${prefix}_${q}_10s_5MB.mp4';

List<Video> seedVideos(DateTime now) {
  DateTime ago(int days) => now.subtract(Duration(days: days));
  return [
    Video(
      id: 'bunny', title: 'Big Buck Bunny, the full film', titleAr: 'الأرنب الضخم، الفيلم كاملاً',
      channelId: 'meadow', category: 'Animation', duration: const Duration(minutes: 9, seconds: 56),
      sources: {0: 'https://media.w3.org/2010/05/bunny/movie.mp4'}, published: ago(2),
      views: 1840000, likes: 92000, credit: _bunny,
      description: 'A gentle giant of a rabbit has had enough of three bullying rodents.',
    ),
    Video(
      id: 'steel', title: 'Tears of Steel, live action and effects', titleAr: 'دموع من فولاذ',
      channelId: 'opencinema', category: 'Films', duration: const Duration(minutes: 12, seconds: 14),
      sources: {720: 'https://download.blender.org/demo/movies/ToS/tears_of_steel_720p.mov'}, published: ago(5),
      views: 623000, likes: 31000, credit: _steel,
      description: 'A group of soldiers and scientists try to rescue the world from robots.',
    ),
    Video(
      id: 'sintel', title: 'Sintel, official trailer', titleAr: 'سنتل، الإعلان الرسمي',
      channelId: 'opencinema', category: 'Trailers', duration: const Duration(seconds: 52),
      sources: {
        for (final q in [1080, 720, 480]) q: 'https://download.blender.org/durian/trailer/sintel_trailer-${q}p.mp4',
      },
      published: ago(9), views: 402000, likes: 26000, credit: _sintel,
      description: 'A lone traveller searches for a lost companion.',
    ),
    Video(
      id: 'bunny-trailer', title: 'Big Buck Bunny trailer', titleAr: 'إعلان الأرنب الضخم',
      channelId: 'meadow', category: 'Trailers', duration: const Duration(seconds: 33),
      sources: {0: 'https://media.w3.org/2010/05/bunny/trailer.mp4'}, published: ago(21),
      views: 118000, likes: 5400, credit: _bunny,
    ),
    Video(
      id: 'bunny-clip', title: 'Forest morning in up to 1080p', titleAr: 'صباح في الغابة بدقة ١٠٨٠',
      channelId: 'framelab', category: 'Clips', duration: const Duration(seconds: 10),
      sources: {for (final q in [1080, 720, 360]) q: _clip('bigbuckbunny', 'Big_Buck_Bunny', q)},
      published: ago(1), views: 7600, likes: 410, credit: _bunny,
      description: 'Ten seconds for checking the quality picker.',
    ),
    Video(
      id: 'sintel-clip', title: 'Sintel in three resolutions', titleAr: 'سنتل بثلاث دقات',
      channelId: 'framelab', category: 'Clips', duration: const Duration(seconds: 10),
      sources: {for (final q in [1080, 720, 360]) q: _clip('sintel', 'Sintel', q)},
      published: ago(14), views: 3100, likes: 150, credit: _sintel,
    ),
  ];
}

const seedComments = <String, List<SeedComment>>{
  'bunny': [
    SeedComment('Sara K.', 'The butterfly scene still gets me.', 5, 214),
    SeedComment('حسين علي', 'الألوان رائعة جداً', 20, 96),
    SeedComment('Omar', 'Those squirrels had it coming.', 50, 41),
  ],
  'steel': [
    SeedComment('Lina', 'Hard to believe this was made with open tools.', 9, 130),
    SeedComment('مريم', 'المؤثرات ممتازة', 30, 44),
  ],
  'sintel': [SeedComment('Yousif', 'I need the full film after this.', 3, 77)],
};
