import 'package:flutter/material.dart';
import 'backend.dart';
import 'models.dart';
import 'ui.dart';
import 'screens2.dart';

AppUser? user; // current logged-in user

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        MatchesTab(), ContestsAllTab(), const MyContestsTab(), const ProfileTab(),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: bg2, border: Border(top: BorderSide(color: cardBorder))),
        child: SafeArea(child: Row(children: [
          _nav(0, Icons.home, 'Home'),
          _nav(1, Icons.emoji_events, 'Contests'),
          _nav(2, Icons.sports_cricket, 'My Teams'),
          _nav(3, Icons.person_outline, 'Profile'),
        ]))));
  }

  Widget _nav(int i, IconData icon, String label) {
    final sel = _tab == i;
    return Expanded(child: InkWell(onTap: () => setState(() => _tab = i), child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: sel ? gold : muted, size: 22),
      const SizedBox(height: 3),
      Text(label, style: TextStyle(color: sel ? gold : muted, fontSize: 10, fontWeight: FontWeight.w800)),
    ]))));
  }
}

// ================= HOME TAB =================
class MatchesTab extends StatefulWidget {
  MatchesTab({super.key});
  @override
  State<MatchesTab> createState() => _MatchesTabState();
}

class _MatchesTabState extends State<MatchesTab> {
  final Backend b = getBackend();
  bool _loading = true;
  List<Match> _matches = [];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final ms = await b.matches();
      if (mounted) setState(() { _matches = ms; _loading = false; });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _display {
    final n = user?.name ?? '';
    if (n.isEmpty || n == 'demo') return 'Player';
    return n;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(child: _loading
        ? const Center(child: CircularProgressIndicator(color: gold))
        : RefreshIndicator(color: gold, onRefresh: _load, child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
              Row(children: [
                const LogoTile(size: 44),
                const SizedBox(width: 10),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('CRICFANTASY', style: TextStyle(color: gold, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 2)),
                  Text(_display, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                ]),
                const Spacer(),
                Container(width: 40, height: 40, decoration: BoxDecoration(shape: BoxShape.circle,
                  color: card, border: Border.all(color: cardBorder)),
                  child: const Icon(Icons.notifications_none, color: muted, size: 20)),
              ]),
              const SizedBox(height: 16),
              _hero(),
              const SizedBox(height: 22),
              const Row(children: [
                Text('Upcoming Matches', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
                Spacer(),
                Text('View All', style: TextStyle(color: gold, fontSize: 13, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 12),
              for (final m in _matches) _matchCard(m),
              if (_matches.isNotEmpty) Container(
                margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: cardBorder)),
                child: Row(children: const [
                  Icon(Icons.emoji_events, color: gold, size: 22),
                  SizedBox(width: 10),
                  Expanded(child: Text('Matches ke andar contest join karo aur leaderboard pe chadho',
                    style: TextStyle(color: muted, fontSize: 12.5, fontWeight: FontWeight.w600))),
                ])),
            ]))));
  }

  Widget _hero() => Container(height: 150,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
      border: Border.all(color: cardBorder),
      boxShadow: [BoxShadow(color: gold.withOpacity(0.06), blurRadius: 18)]),
    child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Stack(fit: StackFit.expand, children: [
      Image.asset('assets/images/splash_batsman.png', fit: BoxFit.cover, alignment: Alignment.centerRight),
      Container(decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
          colors: [bg.withOpacity(0.95), bg.withOpacity(0.7), bg.withOpacity(0.1)]))),
      Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), color: Colors.black.withOpacity(0.35),
            border: Border.all(color: gold.withOpacity(0.7))),
          child: const Text('FREE TO PLAY', style: TextStyle(color: gold, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 2))),
        const SizedBox(height: 8),
        const Text('Aaj ke Matches', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
        const Text('Team banao, contest jeeto', style: TextStyle(color: gold, fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        SizedBox(width: 130, child: GoldButton('Create Team', h: 34, onTap: _matches.isEmpty ? null : () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreateTeamScreen(match: _matches.first)));
          if (mounted) _load();
        })),
      ])),
    ])));

  Widget _matchCard(Match m) => Container(
    margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('${m.format} · ${dtLine(m.startMs)}', style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
        const Spacer(),
        StatusChip(m.status),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        TeamBadge(m.team1, size: 32),
        const SizedBox(width: 8),
        Expanded(child: Text(m.team1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
        const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('VS', style: TextStyle(color: muted, fontWeight: FontWeight.w900, fontSize: 12))),
        Expanded(child: Text(m.team2, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        TeamBadge(m.team2, size: 32),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreateTeamScreen(match: m)));
          if (mounted) _load();
        }, style: OutlinedButton.styleFrom(side: BorderSide(color: gold.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: const Text('Create Team', style: TextStyle(color: gold, fontWeight: FontWeight.w800, fontSize: 13)))),
        const SizedBox(width: 10),
        Expanded(child: GoldButton('Join Contest', h: 40, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => MatchScreen(match: m))))),
      ]),
    ]));
}

// ================= CONTESTS TAB (all matches) =================
class ContestsAllTab extends StatefulWidget {
  ContestsAllTab({super.key});
  @override
  State<ContestsAllTab> createState() => _ContestsAllTabState();
}

class _ContestsAllTabState extends State<ContestsAllTab> {
  final Backend b = getBackend();
  bool _loading = true;
  final List<Map<String, dynamic>> _items = []; // {c: Contest, m: Match}
  bool _paid = false;
  String _q = '';

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final ms = await b.matches();
      _items.clear();
      for (final m in ms) {
        final cs = await b.contestsFor(m.id);
        for (final c in cs) _items.add({'c': c, 'm': m});
      }
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _join(Contest c, Match m) async {
    final u = user;
    List<Team> teams = u != null ? await b.myTeams(u.uid, m.id) : [];
    if (teams.isEmpty && mounted) {
      final created = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreateTeamScreen(match: m)));
      teams = u != null ? await b.myTeams(u.uid, m.id) : [];
      if (created != true && teams.isEmpty) return;
    }
    if (!mounted || u == null) return;
    showModalBottomSheet(context: context, backgroundColor: bg2, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Team choose karo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 12),
        for (final t in teams) ListTile(
          leading: Container(width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(color: gold.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: gold.withOpacity(0.5))),
            child: const Text('T', style: TextStyle(color: gold, fontWeight: FontWeight.w900))),
          title: Text(t.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          subtitle: Text('${t.playerIds.length} players', style: const TextStyle(color: muted, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: gold),
          onTap: () {
            Navigator.of(context).pop();
            b.joinContest(u.uid, c.id, t, c.entryFee);
          }),
      ]))));
  }

  @override
  Widget build(BuildContext context) {
    final visible = _items.where((it) {
      final c = it['c'] as Contest;
      if (_paid ? c.category == 'free' : c.category != 'free') return false;
      if (_q.isNotEmpty && !(c.title.toLowerCase().contains(_q.toLowerCase()))) return false;
      return true;
    }).toList();
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(title: const Text('Contests'), actions: [
        IconButton(icon: const Icon(Icons.search, color: muted), onPressed: () => setState(() => _q = '')),
      ]),
      body: _loading ? const Center(child: CircularProgressIndicator(color: gold)) : Column(children: [
        Container(margin: const EdgeInsets.fromLTRB(16, 8, 16, 0), padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(14), border: Border.all(color: cardBorder)),
          child: Row(children: [
            _pill('Free', !_paid, () => setState(() => _paid = false)),
            _pill('Private', _paid, () => setState(() => _paid = true)),
          ])),
        Container(margin: const EdgeInsets.all(16), padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: cardHi, borderRadius: BorderRadius.circular(16), border: Border.all(color: gold.withOpacity(0.35))),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_paid ? 'Paid contests · Real prizes' : 'Free contests only', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              Text(_paid ? 'Entry fee ho. Winners ko cash milega.' : 'No entry fee. Rewards are coins and badges.',
                style: const TextStyle(color: muted, fontSize: 12)),
            ])),
            const Icon(Icons.emoji_events, color: gold, size: 34),
          ])),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
          for (final it in visible) ContestCard(contest: it['c'], match: it['m'], onJoin: () => _join(it['c'], it['m'])),
          if (visible.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Koi contest nahi mila', style: TextStyle(color: muted)))),
        ])),
      ]));
  }

  Widget _pill(String label, bool sel, VoidCallback onTap) => Expanded(child: GestureDetector(onTap: onTap, child: Container(
    padding: const EdgeInsets.symmetric(vertical: 9), alignment: Alignment.center,
    decoration: BoxDecoration(color: sel ? gold.withOpacity(0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(10), border: Border.all(color: sel ? gold : Colors.transparent)),
    child: Text(label, style: TextStyle(color: sel ? gold : muted, fontWeight: FontWeight.w800, fontSize: 13)))));
}

// ================= MATCH SCREEN (contests for a match) =================
class MatchScreen extends StatefulWidget {
  final Match match;
  const MatchScreen({super.key, required this.match});
  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  final Backend b = getBackend();
  bool _loading = true;
  List<Contest> _contests = [];
  List<Team> _teams = [];

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    setState(() => _loading = true);
    final cs = await b.contestsFor(widget.match.id);
    List<Team> t = [];
    if (user != null) t = await b.myTeams(user!.uid, widget.match.id);
    if (mounted) setState(() { _contests = cs; _teams = t; _loading = false; });
  }

  Future<void> _join(Contest c) async {
    if (_teams.isEmpty) {
      final created = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CreateTeamScreen(match: widget.match)));
      await _load();
      if (created != true) return;
    }
    if (!mounted) return;
    showModalBottomSheet(context: context, backgroundColor: bg2, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Team choose karo', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
        const SizedBox(height: 12),
        for (final t in _teams) ListTile(
          leading: Container(width: 36, height: 36, alignment: Alignment.center,
            decoration: BoxDecoration(color: gold.withOpacity(0.15), shape: BoxShape.circle, border: Border.all(color: gold.withOpacity(0.5))),
            child: Text('T', style: const TextStyle(color: gold, fontWeight: FontWeight.w900))),
          title: Text(t.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          subtitle: Text('${t.playerIds.length} players', style: const TextStyle(color: muted, fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, color: gold),
          onTap: () async {
            Navigator.of(context).pop();
            if (user != null) await b.joinContest(user!.uid, c.id, t, c.entryFee);
            await _load();
          }),
      ]))));
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.match;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(8, 6, 16, 6), child: Row(children: [
          IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => Navigator.of(context).pop()),
          const Text('Contests', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          const Spacer(),
          const Icon(Icons.search, color: muted),
        ])),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: gold)) : ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            Container(padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
              child: Column(children: [
                Text('${m.format} · ${dtLine(m.startMs)}', style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Row(children: [
                  TeamBadge(m.team1, size: 36),
                  const SizedBox(width: 10),
                  Expanded(child: Text(m.team1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const Text('VS', style: TextStyle(color: gold, fontWeight: FontWeight.w900, fontSize: 13)),
                  Expanded(child: Text(m.team2, textAlign: TextAlign.right, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 10),
                  TeamBadge(m.team2, size: 36),
                ]),
              ])),
            const SizedBox(height: 16),
            for (final c in _contests) ContestCard(contest: c, match: m, onJoin: () => _join(c)),
          ])),
      ])));
  }
}

// ================= CONTEST CARD (shared) =================
class ContestCard extends StatelessWidget {
  final Contest contest;
  final Match match;
  final VoidCallback? onJoin;
  const ContestCard({super.key, required this.contest, required this.match, this.onJoin});
  @override
  Widget build(BuildContext context) {
    final c = contest;
    final free = c.category == 'free';
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18), border: Border.all(color: cardBorder)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(c.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
              color: free ? Colors.green.withOpacity(0.12) : gold.withOpacity(0.14),
              border: Border.all(color: free ? Colors.green : gold)),
            child: Text(free ? 'FREE ENTRY' : '₹${fmtNum(c.entryFee)}',
              style: TextStyle(color: free ? Colors.green : gold, fontSize: 11, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _col('SPOTS', fmtNum(c.spots)),
          const SizedBox(width: 18),
          _col('REWARDS', free ? '${fmtNum(c.prizePool)} coins' : '₹${fmtNum(c.prizePool)}', gold),
          const SizedBox(width: 18),
          _col('ENTRY', free ? 'FREE' : '₹${fmtNum(c.entryFee)}', free ? Colors.green : gold),
          const Spacer(),
        ]),
        const SizedBox(height: 12),
        GoldButton('Join Now', h: 40, onTap: onJoin ?? () {}),
      ]));
  }

  Widget _col(String label, String value, [Color? color]) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)),
    const SizedBox(height: 2),
    Text(value, style: TextStyle(color: color ?? Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
  ]);
}
