import 'song_model.dart';

/// A generated mix from the user's own library history. Mixes are ephemeral
/// recommendations, not saved playlists: the generator can be reshuffled at any
/// time without writing to the streaming account.
class HistoryMix {
  final String id;
  final String title;
  final String subtitle;
  final List<SongModel> songs;

  const HistoryMix({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.songs,
  });

  int get count => songs.length;
  bool get isEmpty => songs.isEmpty;
}
