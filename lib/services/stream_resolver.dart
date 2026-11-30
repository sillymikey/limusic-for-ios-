import 'dart:convert';
import 'package:http/http.dart' as http;

class StreamResolver {
  static const String _playerEndpoint =
      'https://music.youtube.com/youtubei/v1/player?prettyPrint=false';

  static const List<Map<String, dynamic>> _clientConfigs = [
    {
      'client': {
        'clientName': 'IOS',
        'clientVersion': '19.29.1',
        'deviceMake': 'Apple',
        'deviceModel': 'iPhone10,2',
        'osName': 'iPhone OS',
        'osVersion': '15.8.8.20H364',
        'hl': 'en',
        'gl': 'IN',
      },
      'userAgent':
          'com.google.ios.youtube/19.29.1 (iPhone10,2; U; CPU iPhone OS 15_8_8 like Mac OS X; en_IN)',
    },
    {
      'client': {
        'clientName': 'ANDROID',
        'clientVersion': '19.29.37',
        'androidSdkVersion': 34,
        'hl': 'en',
        'gl': 'IN',
      },
      'userAgent':
          'com.google.android.youtube/19.29.37 (Linux; U; Android 14; en_IN) gzip',
    },
    {
      'client': {
        'clientName': 'WEB_REMIX',
        'clientVersion': '1.20261101.01.00',
        'hl': 'en',
        'gl': 'IN',
      },
      'userAgent':
          'Mozilla/5.0 (iPhone; CPU iPhone OS 15_8_8 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
    },
  ];

  Future<String> resolveAudioUrl(String videoId) async {
    String lastReason = 'No playable audio format found';

    for (final cfg in _clientConfigs) {
      final clientMap = Map<String, dynamic>.from(cfg['client'] as Map);
      final ua = cfg['userAgent'] as String;

      final payload = jsonEncode({
        'context': {'client': clientMap},
        'videoId': videoId,
        'playbackContext': {
          'contentPlaybackContext': {'signatureTimestamp': 20000},
        },
        'contentCheckOk': true,
        'racyCheckOk': true,
      });

      final res = await http.post(
        Uri.parse(_playerEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': ua,
          'X-Goog-Api-Format-Version': '2',
        },
        body: payload,
      );

      if (res.statusCode != 200) {
        lastReason = 'Player HTTP ${res.statusCode}';
        continue;
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = data['playabilityStatus']?['status'] as String?;
      if (status != null && status != 'OK') {
        lastReason =
            (data['playabilityStatus']?['reason'] as String?) ?? status;
        continue;
      }

      final streamingData = data['streamingData'] as Map<String, dynamic>?;
      final adaptiveFormats =
          (streamingData?['adaptiveFormats'] as List<dynamic>?) ?? const [];

      final candidates = adaptiveFormats
          .whereType<Map<String, dynamic>>()
          .where((f) {
            final mime = (f['mimeType'] as String? ?? '');
            final url = f['url'] as String?;
            return mime.startsWith('audio/') &&
                url != null &&
                url.isNotEmpty &&
                f['signatureCipher'] == null &&
                f['cipher'] == null;
          })
          .toList();

      if (candidates.isEmpty) {
        lastReason = 'Stream requires cipher/signature decoding';
        continue;
      }

      candidates.sort((a, b) {
        final aIsMp4 = (a['mimeType'] as String).contains('mp4') ? 1 : 0;
        final bIsMp4 = (b['mimeType'] as String).contains('mp4') ? 1 : 0;
        if (aIsMp4 != bIsMp4) return bIsMp4.compareTo(aIsMp4);

        final aBr = (a['bitrate'] as num?)?.toInt() ?? 0;
        final bBr = (b['bitrate'] as num?)?.toInt() ?? 0;
        return bBr.compareTo(aBr);
      });

      return candidates.first['url'] as String;
    }

    throw Exception('Could not get direct stream: $lastReason');
  }
}
