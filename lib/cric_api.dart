// Live cricket scores - CricAPI free tier (https://cricapi.com - free key banao)
// Key na ho ya API fail ho to app mock/demo scores dikhati hai (crash nahi hoti)
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';
import 'models.dart';
import 'backend.dart' show docId;

class CricketApi {
  static Future<List<Match>> fetchLive() async {
    if (Config.cricApiKey.isEmpty) return [];
    try {
      final r = await http.get(Uri.parse('https://api.cricapi.com/v1/currentMatches?apikey=${Config.cricApiKey}&offset=0'))
        .timeout(const Duration(seconds: 8));
      final j = jsonDecode(r.body);
      if (j['status'] != 'success') return [];
      final list = (j['data'] ?? []) as List;
      final out = <Match>[];
      for (final m in list) {
        final teams = List<String>.from(m['teams'] ?? []);
        if (teams.length < 2) continue;
        final score = (m['score'] ?? []) as List;
        String s1 = '', s2 = '';
        if (score.isNotEmpty) s1 = '${score[0]['r'] ?? ''}/${score[0]['w'] ?? ''} (${score[0]['o'] ?? ''})';
        if (score.length > 1) s2 = '${score[1]['r'] ?? ''}/${score[1]['w'] ?? ''} (${score[1]['o'] ?? ''})';
        out.add(Match(
          id: m['id']?.toString() ?? docId(),
          team1: teams[0], team2: teams[1],
          t1s: _short(teams[0]), t2s: _short(teams[1]),
          format: _fmtOf(m['matchType'] ?? ''),
          startMs: DateTime.tryParse(m['dateTime'] ?? '')?.millisecondsSinceEpoch ?? 0,
          venue: m['venue'] ?? '',
          status: m['matchStarted'] == true ? 'live' : 'upcoming',
          t1Score: s1, t2Score: s2));
      }
      return out.take(10).toList();
    } catch (_) {
      return []; // offline / rate limit - app mock dikhati hai
    }
  }
  static String _short(String t) {
    final w = t.trim().split(RegExp(r'\s+'));
    if (w.length == 1) return t.substring(0, t.length.clamp(0, 3));
    return w.map((x) => x[0]).join().toUpperCase();
  }
  static String _fmtOf(String t) {
    if (t.toLowerCase().contains('test')) return 'Test';
    if (t.toLowerCase().contains('odi') || t.toLowerCase().contains('50')) return 'ODI';
    return 'T20';
  }
}
