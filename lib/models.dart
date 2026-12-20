class Player {
  final String id, name, team, role; // role: WK BAT AR BOWL
  final double credits;
  Map<String, dynamic> stats; // runs,wickets,fours,sixes,catches,stumpings,runouts,maidens,balls
  Player({required this.id, required this.name, required this.team, required this.role, required this.credits, Map<String, dynamic>? stats}) : stats = stats ?? {};
  factory Player.fromMap(String id, Map<String, dynamic> m) => Player(
    id: id, name: m['name'] ?? '', team: m['team'] ?? '', role: m['role'] ?? 'BAT',
    credits: (m['credits'] ?? 8).toDouble(), stats: Map<String, dynamic>.from(m['stats'] ?? {}));
  Map<String, dynamic> toMap() => {'name': name, 'team': team, 'role': role, 'credits': credits, 'stats': stats};
}

class Match {
  final String id, team1, team2, t1s, t2s, format, venue;
  final int startMs;
  String status; // upcoming / live / completed
  String t1Score, t2Score;
  Match({required this.id, required this.team1, required this.team2, required this.t1s, required this.t2s,
    required this.format, required this.startMs, required this.venue, this.status = 'upcoming',
    this.t1Score = '', this.t2Score = ''});
  factory Match.fromMap(String id, Map<String, dynamic> m) => Match(
    id: id, team1: m['team1'] ?? '', team2: m['team2'] ?? '', t1s: m['t1s'] ?? '', t2s: m['t2s'] ?? '',
    format: m['format'] ?? 'T20', startMs: (m['startMs'] ?? 0) is int ? (m['startMs'] ?? 0) : int.tryParse('${m['startMs']}') ?? 0,
    venue: m['venue'] ?? '', status: m['status'] ?? 'upcoming', t1Score: m['t1Score'] ?? '', t2Score: m['t2Score'] ?? '');
  Map<String, dynamic> toMap() => {'team1': team1, 'team2': team2, 't1s': t1s, 't2s': t2s, 'format': format,
    'startMs': startMs, 'venue': venue, 'status': status, 't1Score': t1Score, 't2Score': t2Score};
}

class Contest {
  final String id, matchId, title, category; // free / paid
  final double entryFee, prizePool, commissionPct, firstPrize;
  final int spots, filled;
  Contest({required this.id, required this.matchId, required this.title, required this.category,
    required this.entryFee, required this.prizePool, required this.commissionPct,
    required this.firstPrize, required this.spots, required this.filled});
  factory Contest.fromMap(String id, Map<String, dynamic> m) => Contest(
    id: id, matchId: m['matchId'] ?? '', title: m['title'] ?? '', category: m['category'] ?? 'free',
    entryFee: ((m['entryFee'] ?? 0) as num).toDouble(), prizePool: ((m['prizePool'] ?? 0) as num).toDouble(),
    commissionPct: ((m['commissionPct'] ?? 10) as num).toDouble(), firstPrize: ((m['firstPrize'] ?? 0) as num).toDouble(),
    spots: (m['spots'] ?? 2) is int ? (m['spots'] ?? 2) : int.tryParse('${m['spots']}') ?? 2,
    filled: (m['filled'] ?? 0) is int ? (m['filled'] ?? 0) : int.tryParse('${m['filled']}') ?? 0);
  Map<String, dynamic> toMap() => {'matchId': matchId, 'title': title, 'category': category, 'entryFee': entryFee,
    'prizePool': prizePool, 'commissionPct': commissionPct, 'firstPrize': firstPrize, 'spots': spots, 'filled': filled};
}

class Team {
  final String id, userId, matchId, name, captainId, viceCaptainId;
  final List<String> playerIds;
  double totalPoints;
  Team({required this.id, required this.userId, required this.matchId, required this.name,
    required this.playerIds, required this.captainId, required this.viceCaptainId, this.totalPoints = 0});
  factory Team.fromMap(String id, Map<String, dynamic> m) => Team(
    id: id, userId: m['userId'] ?? '', matchId: m['matchId'] ?? '', name: m['name'] ?? '',
    playerIds: List<String>.from(m['playerIds'] ?? []), captainId: m['captainId'] ?? '', viceCaptainId: m['viceCaptainId'] ?? '',
    totalPoints: ((m['totalPoints'] ?? 0) as num).toDouble());
  Map<String, dynamic> toMap() => {'userId': userId, 'matchId': matchId, 'name': name, 'playerIds': playerIds,
    'captainId': captainId, 'viceCaptainId': viceCaptainId, 'totalPoints': totalPoints};
}

class WalletTxn {
  final String id, userId, type, status, note; // type: deposit withdraw entry win refund
  final double amount;
  final int ts;
  WalletTxn({required this.id, required this.userId, required this.type, required this.amount,
    required this.status, required this.note, required this.ts});
  factory WalletTxn.fromMap(String id, Map<String, dynamic> m) => WalletTxn(
    id: id, userId: m['userId'] ?? '', type: m['type'] ?? '', amount: ((m['amount'] ?? 0) as num).toDouble(),
    status: m['status'] ?? 'done', note: m['note'] ?? '', ts: (m['ts'] ?? 0) is int ? (m['ts'] ?? 0) : 0);
  Map<String, dynamic> toMap() => {'userId': userId, 'type': type, 'amount': amount, 'status': status, 'note': note, 'ts': ts};
}

class AppUser {
  final String uid, email, name;
  double balance;
  AppUser({required this.uid, required this.email, required this.name, this.balance = 0});
  factory AppUser.fromMap(String id, Map<String, dynamic> m) => AppUser(
    uid: id, email: m['email'] ?? '', name: m['name'] ?? '', balance: ((m['balance'] ?? 0) as num).toDouble());
  Map<String, dynamic> toMap() => {'email': email, 'name': name, 'balance': balance};
}
