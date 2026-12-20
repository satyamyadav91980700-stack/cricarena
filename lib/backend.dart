import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'models.dart';
import 'config.dart';

// Backend: 'mock' demo mode ya Firebase mode (native Auth + Firestore REST)
abstract class Backend {
  Future<AppUser?> signIn(String email, String password);
  Future<AppUser?> signUp(String email, String password, String name);
  Future<void> signOut();
  Future<void> requestDeposit(String uid, double amt);
  Future<void> deleteAccount();
  Future<List<Match>> matches();
  Future<List<Player>> playersFor(String matchId);
  Future<List<Contest>> contestsFor(String matchId);
  Future<List<Team>> myTeams(String uid, String matchId);
  Future<List<Map<String, dynamic>>> entriesFor(String contestId); // contest entries with team points
  Future<List<WalletTxn>> txns(String uid);
  Future<void> joinContest(String uid, String contestId, Team team, double fee);
  Future<void> saveTeam(Team t);
  Future<void> deposit(String uid, double amt, String note);
  Future<void> withdraw(String uid, double amt);
  Future<List<Map<String, dynamic>>> notifications();
}

String docId() => DateTime.now().microsecondsSinceEpoch.toRadixString(36) + (DateTime.now().microsecondsSinceEpoch % 9999).toString();

// ---------------- MOCK (demo) BACKEND ----------------
class MockBackend extends Backend {
  static final Map<String, AppUser> _users = {};
  AppUser? _cur;
  static List<Match> _matches = _seedMatches();
  static Map<String, List<Player>> _players = {};
  static List<Contest> _contests = [];
  static List<Team> _teams = [];
  static List<WalletTxn> _txns = [];
  static List<Map<String, dynamic>> _entries = [];

  static List<Match> _seedMatches() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return [
      Match(id: 'm1', team1: 'India', team2: 'Australia', t1s: 'IND', t2s: 'AUS', format: 'T20',
        startMs: now + 3600000 * 4, venue: 'Wankhede, Mumbai', status: 'upcoming'),
      Match(id: 'm2', team1: 'India', team2: 'England', t1s: 'IND', t2s: 'ENG', format: 'ODI',
        startMs: now + 3600000 * 26, venue: 'Eden Gardens, Kolkata', status: 'upcoming'),
      Match(id: 'm3', team1: 'Mumbai Indians', team2: 'Chennai Super Kings', t1s: 'MI', t2s: 'CSK', format: 'IPL',
        startMs: now + 3600000 * 50, venue: 'Wankhede, Mumbai', status: 'upcoming'),
      Match(id: 'm4', team1: 'India', team2: 'South Africa', t1s: 'IND', t2s: 'SA', format: 'Test',
        startMs: now - 3600000 * 2, venue: 'Newlands, Cape Town', status: 'live', t1Score: '287/6 (72.3)', t2Score: 'Yet to bat'),
      Match(id: 'm5', team1: 'Pakistan', team2: 'Sri Lanka', t1s: 'PAK', t2s: 'SL', format: 'T20',
        startMs: now - 3600000 * 30, venue: 'Gaddafi, Lahore', status: 'completed', t1Score: '192/5', t2Score: '188/9'),
    ];
  }

  static List<Player> seedPlayers(String matchId, String t1, String t2) {
    Player mk(String n, String t, String r, double c) =>
      Player(id: '${matchId}_$n'.replaceAll(' ', '_'), name: n, team: t, role: r, credits: c,
        stats: {'runs': 0, 'balls': 0, 'fours': 0, 'sixes': 0, 'wickets': 0, 'maidens': 0, 'catches': 0, 'stumpings': 0, 'runouts': 0, 'economy': 0});
    return [
      mk('Rohit Sharma', t1, 'BAT', 9.5), mk('Virat Kohli', t1, 'BAT', 10), mk('Shubman Gill', t1, 'BAT', 9),
      mk('Rishabh Pant', t1, 'WK', 9), mk('Hardik Pandya', t1, 'AR', 9), mk('Ravindra Jadeja', t1, 'AR', 8.5),
      mk('Kuldeep Yadav', t1, 'BOWL', 8.5), mk('Jasprit Bumrah', t1, 'BOWL', 9.5), mk('Mohammed Siraj', t1, 'BOWL', 8),
      mk('Suryakumar Yadav', t1, 'BAT', 9), mk('KL Rahul', t1, 'WK', 8.5),
      mk('Steve Smith', t2, 'BAT', 9), mk('Travis Head', t2, 'BAT', 9.5), mk('Glenn Maxwell', t2, 'AR', 9.5),
      mk('Alex Carey', t2, 'WK', 8), mk('Pat Cummins', t2, 'BOWL', 9.5), mk('Mitchell Starc', t2, 'BOWL', 9),
      mk('Josh Hazlewood', t2, 'BOWL', 8.5), mk('Adam Zampa', t2, 'BOWL', 8.5), mk('Cameron Green', t2, 'AR', 8.5),
      mk('Mitchell Marsh', t2, 'AR', 9), mk('Marcus Stoinis', t2, 'AR', 8.5),
    ];
  }

  void _ensure(String matchId, String t1, String t2) {
    _players.putIfAbsent(matchId, () => seedPlayers(matchId, t1, t2));
    if (!_contests.any((c) => c.matchId == matchId)) {
      _contests.addAll([
        Contest(id: 'c_${matchId}_mega', matchId: matchId, title: 'Mega Contest', category: 'paid',
          entryFee: 49, prizePool: 100000, commissionPct: 8, firstPrize: 20000, spots: 2000, filled: 1478),
        Contest(id: 'c_${matchId}_h2h', matchId: matchId, title: 'Head to Head', category: 'paid',
          entryFee: 10, prizePool: 18, commissionPct: 10, firstPrize: 18, spots: 2, filled: 1),
        Contest(id: 'c_${matchId}_r1', matchId: matchId, title: 'Rupee 1 Challenge', category: 'paid',
          entryFee: 1, prizePool: 1.8, commissionPct: 10, firstPrize: 1.8, spots: 2, filled: 0),
        Contest(id: 'c_${matchId}_r5', matchId: matchId, title: 'Beginners 5', category: 'paid',
          entryFee: 5, prizePool: 90, commissionPct: 10, firstPrize: 45, spots: 20, filled: 7),
        Contest(id: 'c_${matchId}_free', matchId: matchId, title: 'Free Practice', category: 'free',
          entryFee: 0, prizePool: 0, commissionPct: 0, firstPrize: 0, spots: 10000, filled: 312),
      ]);
    }
  }

  @override
  Future<AppUser?> signIn(String email, String password) async {
    final u = _users[email] ?? AppUser(uid: 'u_$email'.hashCode.abs().toString(), email: email, name: email.split('@')[0], balance: 500);
    _users[email] = u; _cur = u;
    _txns.add(WalletTxn(id: docId(), userId: u.uid, type: 'bonus', amount: 500, status: 'done', note: 'Welcome bonus (demo)', ts: DateTime.now().millisecondsSinceEpoch));
    return u;
  }
  @override
  Future<AppUser?> signUp(String email, String password, String name) async {
    final u = AppUser(uid: 'u_$email'.hashCode.abs().toString(), email: email, name: name, balance: 500);
    _users[email] = u; _cur = u;
    _txns.add(WalletTxn(id: docId(), userId: u.uid, type: 'bonus', amount: 500, status: 'done', note: 'Welcome bonus (demo)', ts: DateTime.now().millisecondsSinceEpoch));
    return u;
  }
  @override
  Future<void> signOut() async { _cur = null; }
  @override
  Future<void> requestDeposit(String uid, double amt) async { await deposit(uid, amt, 'Add money (demo)'); }
  @override
  Future<void> deleteAccount() async { final cu = _cur; _users.removeWhere((k, u) => u.uid == cu?.uid); _cur = null; }

  @override
  Future<List<Match>> matches() async => _matches;
  @override
  Future<List<Player>> playersFor(String matchId) async {
    final m = _matches.firstWhere((x) => x.id == matchId);
    _ensure(matchId, m.team1, m.team2);
    return _players[matchId]!;
  }
  @override
  Future<List<Contest>> contestsFor(String matchId) async {
    final m = _matches.firstWhere((x) => x.id == matchId);
    _ensure(matchId, m.team1, m.team2);
    return _contests.where((c) => c.matchId == matchId).toList();
  }
  @override
  Future<List<Team>> myTeams(String uid, String matchId) async => _teams.where((t) => t.userId == uid && t.matchId == matchId).toList();
  @override
  Future<List<Map<String, dynamic>>> entriesFor(String contestId) async {
    if (contestId == '__all__') {
      return _entries.map((e) {
        final t = _teams.where((x) => x.id == e['teamId']).toList();
        return {'name': _cur?.name ?? 'You', 'teamName': t.isNotEmpty ? t.first.name : 'Team',
          'points': t.isNotEmpty ? t.first.totalPoints : 0.0, 'isMe': true};
      }).toList();
    }
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < 15; i++) {
      out.add({'name': ['Ravi', 'Aman', 'Sahil', 'Karan', 'Deepak', 'Vikas', 'Rahul', 'Amit'][i % 8] + ' ${i + 1}',
        'teamName': 'Team ${i + 1}', 'points': 690.0 - i * 17.3, 'isMe': false});
    }
    for (final t in _teams.where((t) => _entries.any((e) => e['teamId'] == t.id && e['contestId'] == contestId))) {
      out.add({'name': _cur?.name ?? 'You', 'teamName': t.name, 'points': t.totalPoints, 'isMe': true});
    }
    out.sort((a, b) => (b['points'] as double).compareTo(a['points'] as double));
    return out;
  }
  @override
  Future<List<WalletTxn>> txns(String uid) async => _txns.where((t) => t.userId == uid).toList().reversed.toList();
  @override
  Future<void> joinContest(String uid, String contestId, Team team, double fee) async {
    final c = _contests.firstWhere((x) => x.id == contestId);
    _teams.add(team);
    _entries.add({'contestId': contestId, 'teamId': team.id, 'userId': uid});
    if (fee > 0) {
      _cur!.balance -= fee;
      _txns.add(WalletTxn(id: docId(), userId: uid, type: 'entry', amount: fee, status: 'done', note: 'Entry: ${c.title}', ts: DateTime.now().millisecondsSinceEpoch));
    }
  }
  @override
  Future<void> saveTeam(Team t) async { _teams.add(t); }
  @override
  Future<void> deposit(String uid, double amt, String note) async {
    _cur!.balance += amt;
    _txns.add(WalletTxn(id: docId(), userId: uid, type: 'deposit', amount: amt, status: 'done', note: note, ts: DateTime.now().millisecondsSinceEpoch));
  }
  @override
  Future<void> withdraw(String uid, double amt) async {
    _cur!.balance -= amt;
    _txns.add(WalletTxn(id: docId(), userId: uid, type: 'withdraw', amount: amt, status: 'pending', note: 'Withdrawal request (admin approval)', ts: DateTime.now().millisecondsSinceEpoch));
  }
  @override
  Future<List<Map<String, dynamic>>> notifications() async => [
    {'title': 'Welcome to King11 Fantasy!', 'body': '₹500 demo bonus wallet me add ho gaya (demo mode).', 'ts': DateTime.now().millisecondsSinceEpoch},
    {'title': 'Live match', 'body': 'IND vs SA Test abhi live hai - team banao aur points kamao.', 'ts': DateTime.now().millisecondsSinceEpoch},
  ];
}

// ---------------- FIREBASE REST BACKEND ----------------
class FirebaseBackend extends Backend {
  String? _idToken;
  String? _uid;
  AppUser? _cur;
  String get _base => 'https://firestore.googleapis.com/v1/projects/${Config.firebaseProjectId}/databases/(default)/documents';
  String get _authBase => 'https://identitytoolkit.googleapis.com/v1/accounts';
  Map<String, String> get _hdr => {'Content-Type': 'application/json', if (_idToken != null) 'Authorization': 'Bearer $_idToken'};

  Map<String, dynamic> _toFs(dynamic v) {
    if (v is int) return {'integerValue': '$v'};
    if (v is double) return {'doubleValue': v};
    if (v is bool) return {'booleanValue': v};
    if (v is String) return {'stringValue': v};
    if (v is List) return {'arrayValue': {'values': v.map(_toFs).toList()}};
    if (v is Map<String, dynamic>) return {'mapValue': {'fields': {for (final e in v.entries) e.key: _toFs(e.value)}}};
    return {'stringValue': '$v'};
  }
  dynamic _fromFs(Map<String, dynamic> f) {
    if (f.containsKey('stringValue')) return f['stringValue'];
    if (f.containsKey('integerValue')) return int.tryParse(f['integerValue']) ?? f['integerValue'];
    if (f.containsKey('doubleValue')) return (f['doubleValue'] as num).toDouble();
    if (f.containsKey('booleanValue')) return f['booleanValue'];
    if (f.containsKey('arrayValue')) return ((f['arrayValue']['values'] ?? []) as List).map((e) => _fromFs(Map<String, dynamic>.from(e))).toList();
    if (f.containsKey('mapValue')) return _plain(Map<String, dynamic>.from(f['mapValue']['fields'] ?? {}));
    return null;
  }
  Map<String, dynamic> _plain(Map<String, dynamic> fields) =>
    {for (final e in fields.entries) e.key: _fromFs(Map<String, dynamic>.from(e.value))};

  Future<dynamic> _get(String path) async {
    final r = await _retry(() => http.get(Uri.parse('$_base/$path?key=${Config.firebaseApiKey}'), headers: _hdr));
    if (r.statusCode >= 400) throw Exception('read failed: ${r.statusCode}');
    return jsonDecode(r.body);
  }
  Future<String> _write(String col, Map<String, dynamic> data, [String? id]) async {
    final q = id == null ? 'key=${Config.firebaseApiKey}' : 'documentId=$id&key=${Config.firebaseApiKey}';
    final r = await _retry(() => http.post(Uri.parse('$_base/$col?$q'), headers: _hdr, body: jsonEncode({'fields': {for (final e in data.entries) e.key: _toFs(e.value)}})));
    final j = jsonDecode(r.body);
    if (r.statusCode >= 400) throw Exception('write failed: ${r.statusCode}');
    return (j['name'] as String).split('/').last;
  }
  Future<void> _update(String col, String id, Map<String, dynamic> data) async {
    await _retry(() => http.patch(Uri.parse('$_base/$col/$id?key=${Config.firebaseApiKey}'), headers: _hdr, body: jsonEncode({'fields': {for (final e in data.entries) e.key: _toFs(e.value)}})));
  }
  Future<void> _delete(String col, String id) async {
    final r = await _retry(() => http.delete(Uri.parse('$_base/$col/$id?key=${Config.firebaseApiKey}'), headers: _hdr));
    if (r.statusCode >= 400 && r.statusCode != 404) throw Exception('delete failed: ${r.statusCode}');
  }
  Future<List<Map<String, dynamic>>> _list(String col, [Map<String, dynamic>? filter]) async {
    if (filter == null) {
      final j = await _get(col);
      return ((j['documents'] ?? []) as List).map((d) {
        final name = d['name'] as String;
        return {'_id': name.split('/').last, '_fields': _plain(Map<String, dynamic>.from(d['fields'] ?? {}))};
      }).toList();
    }
    final struct = {
      'structuredQuery': {'from': [{'collectionId': col}], 'where': {'fieldFilter': {
        'field': {'fieldPath': filter.keys.first},
        'op': 'EQUAL',
        'value': _toFs(filter.values.first)}}}};
    final r = await _retry(() => http.post(Uri.parse('$_base:runQuery?key=${Config.firebaseApiKey}'), headers: _hdr, body: jsonEncode(struct)));
    final j = jsonDecode(r.body) as List;
    return j.where((d) => d['document'] != null).map((d) {
      final doc = d['document'];
      return {'_id': (doc['name'] as String).split('/').last, '_fields': _plain(Map<String, dynamic>.from(doc['fields'] ?? {}))};
    }).toList();
  }

  @override
  Future<AppUser?> signIn(String email, String password) async {
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
    _idToken = await cred.user!.getIdToken(); _uid = cred.user!.uid;
    return await _loadOrCreateUser(email, null);
  }
  @override
  Future<AppUser?> signUp(String email, String password, String name) async {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
    _idToken = await cred.user!.getIdToken(); _uid = cred.user!.uid;
    await cred.user!.updateDisplayName(name);
    return await _loadOrCreateUser(email, name);
  }
  // phone OTP native auth ke baad call hota hai
  Future<AppUser?> afterNativeAuth() async => await _loadOrCreateUser(null, null);
  // app start pe purani login session wapas lana
  Future<AppUser?> restoreSession() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null) return null;
    _idToken = await u.getIdToken(); _uid = u.uid;
    return await _loadOrCreateUser(u.email, u.displayName);
  }
  Future<AppUser?> _loadOrCreateUser(String? email, String? name) async {
    final docs = await _list('users');
    var me = (email != null && email.isNotEmpty)
        ? docs.where((d) => (d['_fields']['email'] ?? '') == email).toList()
        : <Map<String, dynamic>>[];
    if (me.isEmpty) me = docs.where((d) => d['_id'] == _uid).toList();
    if (me.isNotEmpty) {
      _cur = AppUser.fromMap(_uid!, Map<String, dynamic>.from(me.first['_fields']));
    } else {
      email = email ?? '';
      name = name ?? (email.isNotEmpty ? email.split('@')[0] : 'Player${DateTime.now().millisecondsSinceEpoch % 100000}');
      await _write('users', {'email': email, 'name': name, 'balance': 500.0}, _uid);
      _cur = AppUser(uid: _uid!, email: email, name: name, balance: 500);
      await _write('wallet_txns', {'userId': _uid, 'type': 'bonus', 'amount': 500.0, 'status': 'done', 'note': 'Welcome bonus', 'ts': DateTime.now().millisecondsSinceEpoch});
    }
    return _cur;
  }
  @override
  Future<void> signOut() async { await FirebaseAuth.instance.signOut(); _idToken = null; _uid = null; _cur = null; }
  @override
  Future<void> requestDeposit(String uid, double amt) async {
    await _write('wallet_txns', {'userId': uid, 'type': 'deposit', 'amount': amt, 'status': 'pending', 'note': 'Add money request', 'ts': DateTime.now().millisecondsSinceEpoch});
  }
  @override
  Future<void> deleteAccount() async {
    try { final txns = await _list('wallet_txns', {'userId': _uid}); for (final d in txns) { await _delete('wallet_txns', d['_id'] as String); } } catch (_) {}
    try { await _delete('users', _uid ?? ''); } catch (_) {}
    final u = FirebaseAuth.instance.currentUser;
    if (u != null) await u.delete();
    _idToken = null; _uid = null; _cur = null;
  }
  // token expire ho jaye to 401 pe ek baar refresh karke retry
  Future<http.Response> _retry(Future<http.Response> Function() fn) async {
    var r = await fn();
    if (r.statusCode == 401) {
      final u = FirebaseAuth.instance.currentUser;
      if (u != null) _idToken = await u.getIdToken(true);
      r = await fn();
    }
    return r;
  }

  @override
  Future<List<Match>> matches() async {
    final docs = await _list('matches');
    return docs.map((d) => Match.fromMap(d['_id'], Map<String, dynamic>.from(d['_fields']))).toList()
      ..sort((a, b) => a.startMs.compareTo(b.startMs));
  }
  @override
  Future<List<Player>> playersFor(String matchId) async {
    final docs = await _list('players');
    return docs.where((d) => d['_fields']['matchId'] == matchId)
      .map((d) => Player.fromMap(d['_id'], Map<String, dynamic>.from(d['_fields']))).toList();
  }
  @override
  Future<List<Contest>> contestsFor(String matchId) async {
    final docs = await _list('contests');
    return docs.where((d) => d['_fields']['matchId'] == matchId)
      .map((d) => Contest.fromMap(d['_id'], Map<String, dynamic>.from(d['_fields']))).toList();
  }
  @override
  Future<List<Team>> myTeams(String uid, String matchId) async {
    final docs = await _list('teams');
    return docs.where((d) => d['_fields']['userId'] == uid && d['_fields']['matchId'] == matchId)
      .map((d) => Team.fromMap(d['_id'], Map<String, dynamic>.from(d['_fields']))).toList();
  }
  @override
  Future<List<Map<String, dynamic>>> entriesFor(String contestId) async {
    final docs = await _list('entries');
    final rows = docs.where((d) => d['_fields']['contestId'] == contestId).toList();
    final out = <Map<String, dynamic>>[];
    for (final e in rows) {
      final tid = e['_fields']['teamId'];
      final tdocs = await _list('teams');
      final t = tdocs.where((x) => x['_id'] == tid).toList();
      out.add({'name': e['_fields']['userName'] ?? 'Player', 'teamName': t.isNotEmpty ? t.first['_fields']['name'] : 'Team',
        'points': ((e['_fields']['points'] ?? 0) as num).toDouble(), 'isMe': e['_fields']['userId'] == _uid});
    }
    out.sort((a, b) => (b['points'] as double).compareTo(a['points'] as double));
    return out;
  }
  @override
  Future<List<WalletTxn>> txns(String uid) async {
    final docs = await _list('wallet_txns', {'userId': uid});
    final l = docs.where((d) => d['_fields']['userId'] == uid)
      .map((d) => WalletTxn.fromMap(d['_id'], Map<String, dynamic>.from(d['_fields']))).toList();
    l.sort((a, b) => b.ts.compareTo(a.ts));
    return l;
  }
  @override
  Future<void> joinContest(String uid, String contestId, Team team, double fee) async {
    final teamId = await saveTeamRetId(team);
    await _write('entries', {'contestId': contestId, 'teamId': teamId, 'userId': uid, 'userName': _cur?.name ?? '', 'points': 0.0, 'ts': DateTime.now().millisecondsSinceEpoch});
    if (fee > 0 && _cur != null) {
      final nb = _cur!.balance - fee;
      _cur!.balance = nb;
      await _update('users', uid, {'balance': nb});
      await _write('wallet_txns', {'userId': uid, 'type': 'entry', 'amount': fee, 'status': 'done', 'note': 'Entry fee', 'ts': DateTime.now().millisecondsSinceEpoch});
    }
  }
  Future<String> saveTeamRetId(Team t) => _write('teams', t.toMap());
  @override
  Future<void> saveTeam(Team t) async { await saveTeamRetId(t); }
  @override
  Future<void> deposit(String uid, double amt, String note) async {
    if (_cur != null) { _cur!.balance += amt; await _update('users', uid, {'balance': _cur!.balance}); }
    await _write('wallet_txns', {'userId': uid, 'type': 'deposit', 'amount': amt, 'status': 'done', 'note': note, 'ts': DateTime.now().millisecondsSinceEpoch});
  }
  @override
  Future<void> withdraw(String uid, double amt) async {
    if (_cur != null) { _cur!.balance -= amt; await _update('users', uid, {'balance': _cur!.balance}); }
    await _write('wallet_txns', {'userId': uid, 'type': 'withdraw', 'amount': amt, 'status': 'pending', 'note': 'Withdrawal request', 'ts': DateTime.now().millisecondsSinceEpoch});
  }
  @override
  Future<List<Map<String, dynamic>>> notifications() async {
    final docs = await _list('notifications');
    docs.sort((a, b) => ((b['_fields']['ts'] ?? 0) as num).compareTo(((a['_fields']['ts'] ?? 0) as num)));
    return docs.take(20).map((d) => Map<String, dynamic>.from(d['_fields'])).toList();
  }
}

Backend getBackend() => Config.backendMode == 'firebase' && Config.firebaseApiKey.startsWith('AI') ? FirebaseBackend() : MockBackend();
