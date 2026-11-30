import 'dart:convert';
import 'package:http/http.dart' as http;

class TrackItem {
  final String videoId;
  final String title;
  final String artist;
  final String thumbnailUrl;

  const TrackItem({
    required this.videoId,
    required this.title,
    required this.artist,
    required this.thumbnailUrl,
  });
}

class YtMusicService {
  static const String _searchEndpoint =
      'https://music.youtube.com/youtubei/v1/search?prettyPrint=false';

  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
    'Origin': 'https://music.youtube.com',
    'Referer': 'https://music.youtube.com/',
    'User-Agent':
        'Mozilla/5.0 (iPhone; CPU iPhone OS 15_8_8 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
  };

  Future<List<TrackItem>> searchSongs(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    final body = jsonEncode({
      'context': {
        'client': {
          'clientName': 'WEB_REMIX',
          'clientVersion': '1.20261101.01.00',
          'hl': 'en',
          'gl': 'IN',
        },
      },
      'query': trimmed,
      'params': 'Eg-KAQwIARAAGAAgACgAMABQAFoPEA==',
    });

    final res = await http.post(
      Uri.parse(_searchEndpoint),
      headers: _headers,
      body: body,
    );

    if (res.statusCode != 200) {
      throw Exception('YouTube Music search failed (${res.statusCode})');
    }

    final decoded = jsonDecode(res.body) as Map<String, dynamic>;
    final results = <TrackItem>[];
    _collectSongs(decoded, results);
    return results;
  }

  void _collectSongs(dynamic node, List<TrackItem> out) {
    if (node is Map<String, dynamic>) {
      final renderer = node['musicResponsiveListItemRenderer'];
      if (renderer is Map<String, dynamic>) {
        final parsed = _parseRenderer(renderer);
        if (parsed != null &&
            !out.any((item) => item.videoId == parsed.videoId)) {
          out.add(parsed);
        }
      }
      for (final value in node.values) {
        _collectSongs(value, out);
      }
    } else if (node is List) {
      for (final item in node) {
        _collectSongs(item, out);
      }
    }
  }

  TrackItem? _parseRenderer(Map<String, dynamic> renderer) {
    String? videoId;

    final playNav = renderer['overlay']?['musicItemThumbnailOverlayRenderer']
        ?['content']?['musicPlayButtonRenderer']?['playNavigationEndpoint']
        ?['watchEndpoint'];
    if (playNav is Map<String, dynamic>) {
      videoId = playNav['videoId'] as String?;
    }

    final flexColumns = renderer['flexColumns'] as List<dynamic>?;
    if (flexColumns == null || flexColumns.isEmpty) return null;

    final titleRuns = flexColumns[0]?['musicResponsiveListItemFlexColumnRenderer']
        ?['text']?['runs'] as List<dynamic>?;
    final title = _joinRuns(titleRuns);
    if (title.isEmpty) return null;

    if (videoId == null && titleRuns != null) {
      for (final run in titleRuns) {
        final id = run?['navigationEndpoint']?['watchEndpoint']?['videoId'];
        if (id is String && id.isNotEmpty) {
          videoId = id;
          break;
        }
      }
    }
    if (videoId == null || videoId.isEmpty) return null;

    String artist = 'Unknown Artist';
    if (flexColumns.length > 1) {
      final subRuns = flexColumns[1]?['musicResponsiveListItemFlexColumnRenderer']
          ?['text']?['runs'] as List<dynamic>?;
      final parsedArtist = _parseArtistFromRuns(subRuns);
      if (parsedArtist.isNotEmpty) {
        artist = parsedArtist;
      }
    }

    String thumb = '';
    final thumbs = renderer['thumbnail']?['musicThumbnailRenderer']?['thumbnail']
        ?['thumbnails'] as List<dynamic>?;
    if (thumbs != null && thumbs.isNotEmpty) {
      final last = thumbs.last;
      if (last is Map<String, dynamic> && last['url'] is String) {
        thumb = last['url'] as String;
      }
    }

    return TrackItem(
      videoId: videoId,
      title: title,
      artist: artist,
      thumbnailUrl: thumb,
    );
  }

  String _joinRuns(List<dynamic>? runs) {
    if (runs == null) return '';
    final buf = StringBuffer();
    for (final r in runs) {
      if (r is Map<String, dynamic> && r['text'] is String) {
        buf.write(r['text'] as String);
      }
    }
    return buf.toString().trim();
  }

  String _parseArtistFromRuns(List<dynamic>? runs) {
    if (runs == null || runs.isEmpty) return '';
    final parts = <String>[];
    for (final r in runs) {
      if (r is! Map<String, dynamic>) continue;
      final text = (r['text'] as String? ?? '').trim();
      if (text.isEmpty || text == '•' || text == '&' || text == ',') continue;
      if (RegExp(r'^\d+:\d{2}$').hasMatch(text) || text.endsWith('plays')) {
        break;
      }
      parts.add(text);
    }
    return parts.join(', ');
  }
}
