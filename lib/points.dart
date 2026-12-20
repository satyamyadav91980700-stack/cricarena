import 'models.dart';
// Fantasy points system (Dream11 jaisa simplified)
class Points {
  static double player(Map<String, dynamic> s) {
    double p = 0;
    final runs = _n(s['runs']); final balls = _n(s['balls']); final fours = _n(s['fours']);
    final sixes = _n(s['sixes']); final wkts = _n(s['wickets']); final maidens = _n(s['maidens']);
    final catches = _n(s['catches']); final stumpings = _n(s['stumpings']); final runouts = _n(s['runouts']);
    p += runs + fours * 1 + sixes * 2;
    if (runs >= 100) p += 16; else if (runs >= 50) p += 8; else if (runs >= 30) p += 4;
    if (runs == 0 && balls > 0) p -= 2; // duck
    p += wkts * 25;
    if (wkts >= 5) p += 25; else if (wkts >= 4) p += 12; else if (wkts >= 3) p += 6;
    p += maidens * 12;
    p += catches * 8 + stumpings * 12 + runouts * 12;
    // economy bonus/penalty (bowlers with 2+ overs)
    final eco = _d(s['economy']);
    if (balls >= 12) {
      if (eco < 5) p += 6; else if (eco < 6) p += 4; else if (eco < 7) p += 2;
      else if (eco > 10) p -= 2; else if (eco > 12) p -= 4;
    }
    return p;
  }
  static double teamTotal(Map<String, Player> players, Team t) {
    double total = 0;
    for (final pid in t.playerIds) {
      final pl = players[pid];
      if (pl == null) continue;
      double pts = player(pl.stats);
      if (pid == t.captainId) pts *= 2; else if (pid == t.viceCaptainId) pts *= 1.5;
      total += pts;
    }
    return total;
  }
  static double _n(dynamic v) => (v is num) ? v.toDouble() : double.tryParse('$v') ?? 0;
  static double _d(dynamic v) => _n(v);
}
