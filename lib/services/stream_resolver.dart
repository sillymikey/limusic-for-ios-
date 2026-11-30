import 'dart:convert';
import 'package:http/http.dart' as http;

class StreamResolver {
  static const String _ytPlayer = 'https://www.youtube.com/youtubei/v1/player?prettyPrint=false';
  static const String _ytmPlayer = 'https://music.youtube.com/youtubei/v1/player?prettyPrint=false';
  static const String _guideUrl = 'https://www.youtube.com/youtubei/v1/guide?prettyPrint=false';

  String? _cachedVisitorData;

  Future<String?> _getVisitorData() async {
    if (_cachedVisitorData != null) return _cachedVisitorData;
    try {
      final client = {'clientName': 'WEB', 'clientVersion': '2.20261101.01.00', 'hl': 'en', 'gl': 'IN'};
      final res = await http.post(Uri.parse(_guideUrl), headers: {'Content-Type': 'application/json', 'User-Agent': 'Mozilla/5.0'}, body: jsonEncode({'context': {'client': client}}));
      if (res.statusCode == 200) { final json = jsonDecode(res.body) as Map<String, dynamic>; _cachedVisitorData = (json['responseContext']?['visitorData']) as String?; }
    } catch (_) {}
    return _cachedVisitorData;
  }

  Map<String, dynamic> _withVisitor(String? vData, Map<String, dynamic> base) { final out = Map<String, dynamic>.from(base); if (vData != null && vData.isNotEmpty) out['visitorData'] = vData; return out; }

  List<Map<String, dynamic>> _configs(String? vData) => [
    {'name': 'IOS', 'ep': _ytPlayer, 'cn': '5', 'cv': '19.29.1', 'ua': 'com.google.ios.youtube/19.29.1 (iPhone14,2; U; CPU iPhone OS 17_6_1 like Mac OS X; en_IN)', 'client': _withVisitor(vData, {'clientName': 'IOS', 'clientVersion': '19.29.1', 'deviceMake': 'Apple', 'deviceModel': 'iPhone14,2', 'osName': 'iPhone OS', 'osVersion': '17.6.1.21G93', 'hl': 'en', 'gl': 'IN'})},
    {'name': 'ANDROID', 'ep': _ytPlayer, 'cn': '3', 'cv': '19.29.37', 'ua': 'com.google.android.youtube/19.29.37 (Linux; U; Android 14; Pixel 7; en_IN)', 'client': _withVisitor(vData, {'clientName': 'ANDROID', 'clientVersion': '19.29.37', 'deviceMake': 'Google', 'deviceModel': 'Pixel 7', 'osName': 'Android', 'osVersion': '14', 'androidSdkVersion': 34, 'hl': 'en', 'gl': 'IN'})},
    {'name': 'MWEB', 'ep': _ytPlayer, 'cn': '2', 'cv': '2.20261101.01.00', 'ua': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_6_1 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Mobile/15E148 Safari/604.1', 'client': _withVisitor(vData, {'clientName': 'MWEB', 'clientVersion': '2.20261101.01.00', 'hl': 'en', 'gl': 'IN'})},
    {'name': 'WEB_REMIX', 'ep': _ytmPlayer, 'cn': '67', 'cv': '1.20261101.01.00', 'ua': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/128.0.0.0 Safari/537.36', 'client': _withVisitor(vData, {'clientName': 'WEB_REMIX', 'clientVersion': '1.20261101.01.00', 'platform': 'DESKTOP', 'hl': 'en', 'gl': 'IN'})},
  ];

  Future<String> resolveAudioUrl(String videoId) async {
    final vData = await _getVisitorData();
    final errors = <String>[];
    for (final cfg in _configs(vData)) {
      final headers = {'Content-Type': 'application/json', 'User-Agent': cfg['ua'] as String, 'X-YouTube-Client-Name': cfg['cn'] as String, 'X-YouTube-Client-Version': cfg['cv'] as String, 'X-Goog-Api-Format-Version': '2'};
      final body = jsonEncode({'context': {'client': cfg['client']}, 'videoId': videoId, 'playbackContext': {'contentPlaybackContext': {'signatureTimestamp': 20000}}, 'contentCheckOk': true, 'racyCheckOk': true});
      final res = await http.post(Uri.parse(cfg['ep'] as String), headers: headers, body: body);
      if (res.statusCode != 200) { errors.add('${cfg['name']}: HTTP ${res.statusCode}'); continue; }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = data['playabilityStatus']?['status'] as String?;
      if (status != null && status != 'OK') { final reason = (data['playabilityStatus']?['reason']) ?? status; errors.add('${cfg['name']}: $reason'); continue; }
      final formats = ((data['streamingData']?['adaptiveFormats']) as List<dynamic>?) ?? const [];
      final audio = formats.whereType<Map<String, dynamic>>().where((f) => ((f['mimeType'] as String?) ?? '').startsWith('audio/') && (f['url'] as String?)?.isNotEmpty == true && f['signatureCipher'] == null && f['cipher'] == null).toList();
      if (audio.isEmpty) { errors.add('${cfg['name']}: cipher-only/no-url'); continue; }
      audio.sort((a, b) { final aMp4 = (a['mimeType'] as String).contains('mp4') ? 1 : 0; final bMp4 = (b['mimeType'] as String).contains('mp4') ? 1 : 0; if (aMp4 != bMp4) return bMp4.compareTo(aMp4); return (((b['bitrate'] as num?)?.toInt()) ?? 0).compareTo(((a['bitrate'] as num?)?.toInt()) ?? 0); });
      return audio.first['url'] as String;
    }
    throw Exception('Could not get direct stream (${errors.join(' | ')})');
  }
}