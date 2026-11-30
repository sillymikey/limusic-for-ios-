import 'package:flutter_test/flutter_test.dart';
import 'package:limusic_for_ios/services/stream_resolver.dart';
import 'package:limusic_for_ios/services/ytmusic_service.dart';

void main() {
  test('live search and stream resolve', () async {
    final yt = YtMusicService();
    final res = StreamResolver();
    final tracks = await yt.searchSongs('believer imagine dragons');
    expect(tracks, isNotEmpty);
    final url = await res.resolveAudioUrl(tracks.first.videoId);
    expect(url, startsWith('https://'));
  });
}