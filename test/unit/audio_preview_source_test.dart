import 'package:flutter_test/flutter_test.dart';
import 'package:remusic/data/models/song_model.dart';
import 'package:remusic/domain/services/audio_analysis_service.dart';

SongModel _song({
  String id = 'id',
  String? preview,
  String? art,
  String source = 'spotify',
  String? appleId,
}) =>
    SongModel(
      spotify_id: id,
      title: 'Song',
      artist: 'Artist',
      days_saved: 1,
      play_count: 0,
      size_mb: 3,
      preview_url: preview,
      album_art_url: art,
      source_service: source,
      apple_music_id: appleId,
    );

void main() {
  test('preview keys use the network URL until the source is local', () {
    final streamed = _song(preview: 'https://preview.test/a.mp3');
    expect(
      AudioAnalysisService.preview_key_for(streamed),
      'url:https://preview.test/a.mp3',
    );

    final local = _song(
      id: '456',
      art: 'mpmedia://456',
      source: 'apple_music',
      appleId: '456',
    );
    expect(AudioAnalysisService.preview_key_for(local), 'local:456');
  });

  test('only downloaded Apple Music items qualify for local playback', () {
    final local = _song(
      id: '456',
      art: 'mpmedia://456',
      source: 'apple_music',
      appleId: '456',
    );
    expect(AudioAnalysisService.is_local_apple_song(local), isTrue);

    expect(
      AudioAnalysisService.is_local_apple_song(
        _song(id: '789', art: 'https://art.test/cover.jpg', source: 'apple_music'),
      ),
      isFalse,
    );
    expect(
      AudioAnalysisService.is_local_apple_song(
        _song(id: '456', art: 'mpmedia://456', source: 'spotify'),
      ),
      isFalse,
    );

    // A downloaded row merged with its MusicKit library twin keeps the local
    // persistent id as the primary key and gains the MusicKit id + artwork.
    final merged = _song(
      id: '456',
      art: 'https://art.test/cover.jpg',
      source: 'apple_music',
      appleId: 'musicKit-456',
    );
    expect(AudioAnalysisService.is_local_apple_song(merged), isTrue);

    final full = _song(
      id: 'musicKit-456',
      art: 'https://art.test/cover.jpg',
      source: 'apple_music',
      appleId: 'musicKit-456',
    );
    expect(AudioAnalysisService.is_local_apple_song(full), isFalse);
  });
}
