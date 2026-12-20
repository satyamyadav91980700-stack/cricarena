import 'package:flutter/material.dart';

// ---- CricFantasy design system (navy + gold premium) ----
const bg = Color(0xFF060D33);
const bg2 = Color(0xFF0A1147);
const card = Color(0xFF0A1451);
const cardHi = Color(0xFF121E6B);
const cardBorder = Color(0xFF2B3C8F);
const gold = Color(0xFFF5C542);
const goldSoft = Color(0xFFFFD86B);
const goldDeep = Color(0xFFE8A317);
const muted = Color(0xFF8A93B2);

String fmtNum(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

String dtLine(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  const mo = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  var h = d.hour;
  final am = h >= 12 ? 'PM' : 'AM';
  h = h % 12;
  if (h == 0) h = 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day} ${mo[d.month - 1]} · $h:$m $am';
}

String code3(String team) {
  final t = team.replaceAll(RegExp(r'[^A-Za-z]'), '');
  if (t.length >= 3) return t.substring(0, 3).toUpperCase();
  return team.toUpperCase();
}

const teamPalette = [Color(0xFF1E6FD9), Color(0xFF7B3FE4), Color(0xFF189A5A), Color(0xFFE4572E), Color(0xFF2AA7C9), Color(0xFFB83280)];
Color teamColor(String team) => teamPalette[team.hashCode.abs() % teamPalette.length];

class CrownPainter extends CustomPainter {
  final Color color;
  CrownPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Path()
      ..moveTo(w * 0.10, h * 0.62)
      ..lineTo(w * 0.10, h * 0.36)
      ..lineTo(w * 0.30, h * 0.50)
      ..lineTo(w * 0.50, h * 0.20)
      ..lineTo(w * 0.70, h * 0.50)
      ..lineTo(w * 0.90, h * 0.36)
      ..lineTo(w * 0.90, h * 0.62)
      ..close();
    final s = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(p, s);
    canvas.drawLine(Offset(w * 0.10, h * 0.78), Offset(w * 0.90, h * 0.78), s);
    final dot = Paint()..color = color;
    canvas.drawCircle(Offset(w * 0.10, h * 0.34), size.width * 0.05, dot);
    canvas.drawCircle(Offset(w * 0.50, h * 0.18), size.width * 0.05, dot);
    canvas.drawCircle(Offset(w * 0.90, h * 0.34), size.width * 0.05, dot);
  }

  @override
  bool shouldRepaint(covariant CrownPainter old) => old.color != color;
}

class LogoTile extends StatelessWidget {
  final double size;
  const LogoTile({super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
          color: const Color(0xFF162142),
          borderRadius: BorderRadius.circular(size * 0.28),
          border: Border.all(color: gold.withOpacity(0.55), width: 1.2),
          boxShadow: [BoxShadow(color: gold.withOpacity(0.12), blurRadius: 12, spreadRadius: 1)]),
      child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Image.asset('assets/logo.png', width: size, height: size, fit: BoxFit.cover)));
}

class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double h;
  const GoldButton(this.label, {super.key, this.onTap, this.h = 46});
  @override
  Widget build(BuildContext context) => Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Material(
          color: Colors.transparent,
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                  height: h,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(colors: [goldSoft, goldDeep]),
                      boxShadow: [BoxShadow(color: gold.withOpacity(0.30), blurRadius: 14, offset: const Offset(0, 4))]),
                  child: Text(label,
                      style: const TextStyle(color: Color(0xFF1B1400), fontWeight: FontWeight.w900, fontSize: 15))))));
}

class TeamBadge extends StatelessWidget {
  final String team;
  final double size;
  const TeamBadge(this.team, {super.key, this.size = 34});
  @override
  Widget build(BuildContext context) {
    final c = teamColor(team);
    return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.white24, width: 1)),
        child: Stack(alignment: Alignment.center, children: [
          Positioned(top: size * 0.08, child: Icon(Icons.star, color: gold, size: size * 0.22)),
          Padding(padding: EdgeInsets.only(top: size * 0.16), child: Text(code3(team), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: size * 0.23))),
        ]));
  }
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final live = status == 'live';
    final done = status == 'completed';
    final c = live ? const Color(0xFFFF5A5A) : done ? muted : gold;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: c.withOpacity(0.6))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (live) ...[Icon(Icons.circle, color: c, size: 7), const SizedBox(width: 5)],
          Text(status.toUpperCase(), style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
        ]));
  }
}
