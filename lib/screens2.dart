import 'package:flutter/material.dart';
import 'backend.dart';
import 'models.dart';
import 'ui.dart';
import 'screens.dart';
import 'main.dart' show Root, gotoLogin;

// ================= CREATE TEAM =================
class CreateTeamScreen extends StatefulWidget {
  final Match match;
  const CreateTeamScreen({super.key, required this.match});
  @override
  State<CreateTeamScreen> createState() => _CreateTeamScreenState();
}

class _CreateTeamScreenState extends State<CreateTeamScreen> {
  final Backend b = getBackend();
  List<Player> _players = [];
  final Set<String> _picked = {};
  String _filter = 'WK';
  bool _loading = true;
  bool _captainStep = false;
  String? _captain, _vice;
  String? _err;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final p = await b.playersFor(widget.match.id);
    if (mounted) setState(() { _players = p; _loading = false; });
  }

  double get creditsUsed => _players.where((p) => _picked.contains(p.id)).fold(0.0, (s, p) => s + p.credits);
  bool get valid => _picked.length == 11 && (100 - creditsUsed) >= 0;

  void _toggle(Player p) {
    if (_captainStep) {
      if (!_picked.contains(p.id)) return;
      setState(() {
        if (_vice == p.id) { _vice = null; return; }
        if (_captain == p.id) { _vice = p.id; _captain = null; return; }
        _captain = p.id; _vice = null;
      });
      return;
    }
    if (_picked.contains(p.id)) {
      setState(() => _picked.remove(p.id));
    } else if (_picked.length < 11 && (100 - creditsUsed) >= p.credits) {
      setState(() => _picked.add(p.id));
    }
  }

  Future<void> _save() async {
    final u = user;
    if (u == null) { setState(() => _err = 'Pehle login karo'); return; }
    try {
      await b.saveTeam(Team(
        id: docId(), userId: u.uid, matchId: widget.match.id, name: 'T${u.uid.substring(0, 4)}',
        playerIds: _players.where((p) => _picked.contains(p.id)).map((p) => p.id).toList(),
        captainId: _captain ?? '', viceCaptainId: _vice ?? '',
      ));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Team ban gayi!'), backgroundColor: Colors.green));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() => _err = 'Save fail: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _players.where((p) => p.role == _filter).toList();
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(child: Column(children: [
        _header(),
        const SizedBox(height: 8),
        _roleTabs(),
        const SizedBox(height: 10),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: gold)) : Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 4),
            itemCount: shown.length,
            separatorBuilder: (_, __) => const Divider(color: Color(0x0DFFFFFF), height: 1, indent: 14, endIndent: 14),
            itemBuilder: (c, i) {
              final p = shown[i];
              final picked = _picked.contains(p.id);
              return InkWell(onTap: () => _toggle(p), child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(children: [
                  TeamBadge(p.team, size: 38),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('${p.role} · ${p.team}', style: const TextStyle(color: muted, fontSize: 11)),
                  ])),
                  Text('${fmtNum(p.credits)}', style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 15)),
                  const SizedBox(width: 12),
                  _pickButton(picked),
                ])));
            }))),
        _bottomBar(),
      ])));
  }

  Widget _header() => Padding(padding: const EdgeInsets.fromLTRB(8, 6, 16, 0), child: Row(children: [
    IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.of(context).pop(false)),
    Text(_captainStep ? 'Captain & Vice-Captain' : 'Create Team', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
    const Spacer(),
    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
      const Text('Max 11 Players', style: TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700)),
      const SizedBox(height: 2),
      Row(children: [
        Text('${fmtNum(100 - creditsUsed)}', style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(width: 4),
        const Text('Credits', style: TextStyle(color: muted, fontSize: 11)),
      ]),
    ]),
  ]));

  Widget _roleTabs() => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
    for (final r in ['WK', 'BAT', 'AR', 'BOWL']) _rolePill(r),
  ]));

  Widget _rolePill(String r) {
    final sel = _filter == r;
    return Expanded(child: GestureDetector(onTap: () => setState(() { _filter = r; }), child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(vertical: 9), alignment: Alignment.center,
      decoration: BoxDecoration(color: sel ? gold.withOpacity(0.10) : card, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: sel ? gold : cardBorder)),
      child: Text(r, style: TextStyle(color: sel ? gold : muted, fontWeight: FontWeight.w800, fontSize: 13)))));
  }

  Widget _pickButton(bool picked) => Container(width: 34, height: 34, alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle,
      color: picked ? gold : Colors.transparent, border: Border.all(color: picked ? gold : gold.withOpacity(0.6), width: 1.5)),
    child: Icon(picked ? Icons.check : Icons.add, color: picked ? const Color(0xFF1B1400) : gold, size: 18));

  Widget _stat(String label, String value, {Color? color}) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 8), alignment: Alignment.center,
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12), border: Border.all(color: cardBorder)),
    child: Column(children: [
      Text(label, style: const TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
      const SizedBox(height: 2),
      Text(value, style: TextStyle(color: color ?? Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
    ])));

  Widget _bottomBar() => Container(padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
    decoration: const BoxDecoration(color: bg2, border: Border(top: BorderSide(color: cardBorder))),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      if (_err != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_err!, style: const TextStyle(color: Color(0xFFFF5A5A), fontSize: 12))),
      Row(children: [
        _stat('SELECTED', '${_picked.length}/11', color: gold),
        const SizedBox(width: 10),
        _stat('CREDITS LEFT', fmtNum(100 - creditsUsed)),
      ]),
      const SizedBox(height: 8),
      Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: gold.withOpacity(0.06), borderRadius: BorderRadius.circular(10),
          border: Border.all(color: gold.withOpacity(0.3))),
        child: Row(children: const [
          Icon(Icons.info_outline, color: gold, size: 16),
          SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Captain 2x · Vice-Captain 1.5x', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
            Text('Points follow our scoring rules, applied to the real scorecard.', style: TextStyle(color: muted, fontSize: 10.5)),
          ])),
        ])),
      const SizedBox(height: 10),
      _captainStep ? Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => setState(() { _captainStep = false; }), style: OutlinedButton.styleFrom(side: const BorderSide(color: cardBorder), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          child: const Text('Back', style: TextStyle(color: muted, fontWeight: FontWeight.w800)))),
        const SizedBox(width: 10),
        Expanded(flex: 2, child: GoldButton('Team Save Karo', h: 46, onTap: valid ? _save : null)),
      ]) : Row(children: [
        _cvcBtn('C', _captain != null, () { setState(() => _captain = null); }),
        const SizedBox(width: 8),
        _cvcBtn('VC', _vice != null, () { setState(() => _vice = null); }),
        const SizedBox(width: 8),
        Expanded(child: GoldButton('Next', h: 46, onTap: valid ? () => setState(() => _captainStep = true) : null)),
      ]),
    ]));

  Widget _cvcBtn(String label, bool active, VoidCallback onTap) => GestureDetector(onTap: onTap, child: Container(
    width: 46, height: 46, alignment: Alignment.center,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
      border: Border.all(color: active ? gold : cardBorder), color: active ? gold.withOpacity(0.12) : card),
    child: Text(label, style: TextStyle(color: active ? gold : muted, fontWeight: FontWeight.w900, fontSize: 13))));
}

// ================= LEADERBOARD =================
class LeaderboardScreen extends StatefulWidget {
  final Contest contest;
  const LeaderboardScreen({super.key, required this.contest});
  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final Backend b = getBackend();
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  int _tab = 0;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final es = await b.entriesFor(widget.contest.id);
    es.sort((a, c) => (c['points'] as num).compareTo(a['points'] as num));
    if (mounted) setState(() { _rows = es; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(8, 6, 16, 6), child: Row(children: [
          IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.of(context).pop()),
          const Text('Leaderboard', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          const Spacer(),
          const Icon(Icons.star, color: gold, size: 20),
        ])),
        _tabs(),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: gold)) : ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            _rankCard(),
            const SizedBox(height: 16),
            const Row(children: [
              Text('Top Players', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              Spacer(),
              Text('Live', style: TextStyle(color: gold, fontSize: 12, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 10),
            Container(decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
              child: Column(children: [
                for (final r in _visibleRows) _row(r),
                if (_visibleRows.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Koi player nahi', style: TextStyle(color: muted))),
              ])),
          ])),
      ])));
  }

  List<Map<String, dynamic>> get _visibleRows {
    if (_tab == 1) return [];
    if (_tab == 2) return _rows.where((r) => (r['isMe'] as bool? ?? false)).toList();
    return _rows;
  }

  Widget _tabs() => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
    for (final t in ['Overall', 'Friends', 'My Rank']) _tabPill(t),
  ]));

  Widget _tabPill(String t) {
    final i = ['Overall', 'Friends', 'My Rank'].indexOf(t);
    final sel = _tab == i;
    return Expanded(child: GestureDetector(onTap: () => setState(() => _tab = i), child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 3), padding: const EdgeInsets.symmetric(vertical: 9), alignment: Alignment.center,
      decoration: BoxDecoration(color: sel ? gold.withOpacity(0.10) : card, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: sel ? gold : cardBorder)),
      child: Text(t, style: TextStyle(color: sel ? gold : muted, fontWeight: FontWeight.w800, fontSize: 13)))));
  }

  Widget _rankCard() {
    final idx = _rows.indexWhere((r) => (r['isMe'] as bool? ?? false));
    final rank = idx >= 0 ? idx + 1 : null;
    return Container(padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardHi, borderRadius: BorderRadius.circular(20), border: Border.all(color: gold.withOpacity(0.35))),
      child: Column(children: [
        const Text('YOUR RANK', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2)),
        const SizedBox(height: 4),
        Text(rank == null ? '--' : '#$rank', style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 40)),
        Text('out of ${_rows.length} players', style: const TextStyle(color: muted, fontSize: 12)),
      ]));
  }

  Widget _row(Map<String, dynamic> r) {
    final i = _rows.indexOf(r);
    final rank = i + 1;
    final me = r['isMe'] as bool? ?? false;
    final top = rank <= 3;
    final avatarColor = top ? gold : const Color(0xFF2A3556);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: me ? BoxDecoration(color: gold.withOpacity(0.07), borderRadius: BorderRadius.circular(18),
        border: Border(top: BorderSide(color: cardBorder))) : null,
      child: Row(children: [
        SizedBox(width: 30, child: Text(top ? '$rank' : '#$rank',
          style: TextStyle(color: top ? gold : muted, fontWeight: FontWeight.w900, fontSize: top ? 16 : 13))),
        Container(width: 34, height: 34, alignment: Alignment.center,
          decoration: BoxDecoration(color: avatarColor, shape: BoxShape.circle),
          child: Text(me ? 'Y' : 'P', style: TextStyle(color: top ? const Color(0xFF1B1400) : Colors.white, fontWeight: FontWeight.w900, fontSize: 13))),
        const SizedBox(width: 10),
        Expanded(child: Text(me ? 'You' : 'Player ${rank}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14))),
        Text('${fmtNum(r['points'] as num)} pts', style: TextStyle(color: top ? gold : Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
      ]));
  }
}

// ================= MY TEAMS TAB =================
class MyContestsTab extends StatefulWidget {
  const MyContestsTab({super.key});
  @override
  State<MyContestsTab> createState() => _MyContestsTabState();
}

class _MyContestsTabState extends State<MyContestsTab> {
  final Backend b = getBackend();
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final u = user;
      final ms = await b.matches();
      final list = <Map<String, dynamic>>[];
      for (final m in ms) {
        final cs = await b.contestsFor(m.id);
        for (final c in cs) {
          final es = await b.entriesFor(c.id);
          for (final e in es) {
            if (u != null && e['userId'] == u.uid) list.add({'e': e, 'c': c, 'm': m});
          }
        }
      }
      if (mounted) setState(() { _items = list; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(title: const Text('My Teams')),
      body: _loading ? const Center(child: CircularProgressIndicator(color: gold)) : _items.isEmpty
        ? const Center(child: Text('Abhi koi team nahi bani. Home pe match kholo!', style: TextStyle(color: muted)))
        : ListView(padding: const EdgeInsets.all(16), children: [
            for (final it in _items) Container(
              margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
              child: Row(children: [
                Container(width: 40, height: 40, alignment: Alignment.center,
                  decoration: BoxDecoration(color: gold.withOpacity(0.12), shape: BoxShape.circle, border: Border.all(color: gold.withOpacity(0.5))),
                  child: const Text('T', style: TextStyle(color: gold, fontWeight: FontWeight.w900))),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${(it['e'] as Map)['teamName']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                  Text('${(it['c'] as Contest).title} · ${(it['m'] as Match).team1} vs ${(it['m'] as Match).team2}',
                    style: const TextStyle(color: muted, fontSize: 11.5)),
                ])),
                Text('${fmtNum((it['e'] as Map)['points'] as num)} pts', style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 13)),
              ])),
          ]));
  }
}

// ================= WALLET =================
class WalletScreen extends StatefulWidget {
  WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final Backend b = getBackend();
  double _bal = 0;
  List<WalletTxn> _txns = [];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final u = user;
    if (u == null) return;
    final bal = u.balance;
    final tx = await b.txns(u.uid);
    if (mounted) setState(() { _bal = bal; _txns = tx; });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(title: const Text('Wallet')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1A2A5E), card]),
            border: Border.all(color: gold.withOpacity(0.4))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('BALANCE', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 2)),
            const SizedBox(height: 6),
            Text('₹${fmtNum(_bal)}', style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 34)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: GoldButton('Add Money', h: 44, onTap: () async { await b.requestDeposit(user!.uid, 100); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request bhej di, admin approve karega'))); await _load(); })),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton(onPressed: () async { await b.withdraw(user!.uid, 50); await _load(); },
                style: OutlinedButton.styleFrom(side: BorderSide(color: gold.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: const Text('Withdraw', style: TextStyle(color: gold, fontWeight: FontWeight.w800)))),
            ]),
          ])),
        const SizedBox(height: 18),
        const Text('Transactions', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        for (final t in _txns) Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: cardBorder)),
          child: Row(children: [
            Container(width: 34, height: 34, alignment: Alignment.center,
              decoration: BoxDecoration(color: t.type == 'deposit' ? Colors.green.withOpacity(0.15) : Colors.red.withOpacity(0.15), shape: BoxShape.circle),
              child: Icon(t.type == 'deposit' ? Icons.south_west : Icons.north_east, color: t.type == 'deposit' ? Colors.green : Colors.red, size: 16)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.note, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
              Text('${t.type.toUpperCase()} · ${t.status}', style: const TextStyle(color: muted, fontSize: 11)),
            ])),
            Text('₹${fmtNum(t.amount)}', style: TextStyle(color: t.type == 'deposit' ? Colors.green : Colors.red, fontWeight: FontWeight.w900, fontSize: 14)),
          ])),
        if (_txns.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Koi transaction nahi', style: TextStyle(color: muted)))),
      ]));
  }
}

// ================= PROFILE TAB =================
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    final b = getBackend();
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(child: Container(width: 84, height: 84, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: gold.withOpacity(0.12), border: Border.all(color: gold, width: 2)),
          child: Text(user?.name.isEmpty == false ? user!.name[0].toUpperCase() : 'P',
            style: const TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 32)))),
        const SizedBox(height: 12),
        Center(child: Text(user?.name == 'demo' ? 'Player' : (user?.name ?? 'Player'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20))),
        Center(child: Text(user?.email ?? '', style: const TextStyle(color: muted, fontSize: 13))),
        const SizedBox(height: 8),
        Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: gold.withOpacity(0.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: gold)),
          child: const Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.account_balance_wallet, color: gold, size: 16),
            SizedBox(width: 6),
            Text('Wallet', style: TextStyle(color: gold, fontWeight: FontWeight.w800, fontSize: 13)),
          ]))),
        const SizedBox(height: 20),
        Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
          child: Row(children: [
            const Icon(Icons.emoji_events, color: gold, size: 22),
            const SizedBox(width: 12),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('CricFantasy', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              Text('Version 1.0 · Demo mode', style: TextStyle(color: muted, fontSize: 12)),
            ])),
            const Icon(Icons.chevron_right, color: muted),
          ])),
        for (final t in ['Notifications', 'Fair Play Rules', 'Help & Support']) ListTile(
          onTap: () {},
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          tileColor: card,
          title: Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: const Icon(Icons.chevron_right, color: muted),
        ),
        const SizedBox(height: 12),
        ListTile(onTap: () async { await b.signOut(); user = null; gotoLogin(context); },
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          tileColor: card,
          leading: const Icon(Icons.logout, color: gold),
          title: const Text('Logout', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: const Icon(Icons.chevron_right, color: muted)),
        if (b is! MockBackend) ListTile(onTap: () => _confirmDeleteAccount(context, b),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          tileColor: card,
          leading: const Icon(Icons.delete_forever, color: Color(0xFFFF5A5A)),
          title: const Text('Account Delete (saara data delete)', style: TextStyle(color: Color(0xFFFF5A5A), fontWeight: FontWeight.w700, fontSize: 14)),
          trailing: const Icon(Icons.chevron_right, color: muted)),
        if (b is MockBackend) const Center(child: Text('DEMO MODE', style: TextStyle(color: muted, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800))),
      ]));
  }
}

// Account delete confirm + execute (privacy right)
Future<void> _confirmDeleteAccount(BuildContext context, Backend b) async {
  final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
    backgroundColor: const Color(0xFF141936),
    title: const Text('Account delete?', style: TextStyle(color: Colors.white)),
    content: const Text('Tumhara account, wallet history aur data delete ho jayega. Ye wapas nahi aata.', style: TextStyle(color: Colors.white70)),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Nahi', style: TextStyle(color: Colors.white70))),
      TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Haan, delete karo', style: TextStyle(color: Color(0xFFFF5A5A)))),
    ]));
  if (ok == true) {
    await b.deleteAccount();
    user = null;
    if (context.mounted) gotoLogin(context);
  }
}
