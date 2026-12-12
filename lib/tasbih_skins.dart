import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'hijri.dart';
import 'prayer.dart';
import 'quran.dart' show ar;
import 'store.dart';

Color _lighten(Color c, double t) => Color.lerp(c, Colors.white, t) ?? c;
Color _darken(Color c, double t) => Color.lerp(c, Colors.black, t) ?? c;

// ====================== مسبحة بالخرز ======================
class BeadsTasbih extends StatefulWidget {
  final Store s;
  const BeadsTasbih(this.s, {super.key});
  @override
  State<BeadsTasbih> createState() => _BeadsTasbihState();
}

class _BeadsTasbihState extends State<BeadsTasbih> with SingleTickerProviderStateMixin {
  static const n = 33;
  late final AnimationController ctl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1.0);
  double base = 0;

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  void _tap() {
    widget.s.tap();
    base += 2 * pi / n;
    ctl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.s;
    final w = (MediaQuery.of(context).size.width * 0.88).clamp(260.0, 380.0).toDouble();
    final h = w * 1.12;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: SizedBox(
        width: w,
        height: h,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: ctl,
              builder: (context, _) {
                final off = -(1 - Curves.easeOut.transform(ctl.value)) * (2 * pi / n);
                return CustomPaint(
                  size: Size(w, h),
                  painter: _BeadsPainter(base + off, n, cs.primary, cs.tertiary),
                );
              },
            ),
            Positioned(
              top: h * 0.16,
              child: Column(
                children: [
                  SizedBox(
                    width: w * 0.5,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        transitionBuilder: (c, a) => ScaleTransition(
                          scale: Tween<double>(begin: 0.8, end: 1).animate(a),
                          child: FadeTransition(opacity: a, child: c),
                        ),
                        child: Text(
                          '${s.inRound}',
                          key: ValueKey(s.count),
                          style: TextStyle(
                              fontSize: 76, fontWeight: FontWeight.bold, color: cs.onSurface),
                        ),
                      ),
                    ),
                  ),
                  if (s.roundDone)
                    Text('اكتملت الجولة',
                        style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold))
                  else if (s.target > 0)
                    Text('من ${ar(s.target)}', style: TextStyle(color: cs.onSurfaceVariant))
                  else
                    Text('تسبيح مفتوح', style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  if (s.target > 0)
                    Text('الجولات: ${ar(s.rounds)}',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BeadsPainter extends CustomPainter {
  final double rot;
  final int n;
  final Color base, gold;
  _BeadsPainter(this.rot, this.n, this.base, this.gold);

  void _bead(Canvas canvas, Offset o, double r, Color c) {
    canvas.drawCircle(o + Offset(r * 0.18, r * 0.3), r, Paint()..color = Colors.black.withAlpha(60));
    final rect = Rect.fromCircle(center: o, radius: r);
    canvas.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.45),
          radius: 1.0,
          colors: [_lighten(c, 0.55), c, _darken(c, 0.45)],
          stops: const [0, 0.5, 1],
        ).createShader(rect),
    );
    canvas.drawCircle(o + Offset(-r * 0.32, -r * 0.38), r * 0.2, Paint()..color = Colors.white.withAlpha(130));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.46);
    final rad = size.width * 0.385;
    final br = size.width * 0.036;
    canvas.drawCircle(
        c,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = _darken(base, 0.4).withAlpha(200));
    for (var i = 0; i < n; i++) {
      final a = pi / 2 + 2 * pi * i / n + rot;
      final o = c + Offset(rad * cos(a), rad * sin(a));
      final spacer = i % (n ~/ 3) == 0;
      _bead(canvas, o, spacer ? br * 1.18 : br, spacer ? gold : base);
    }
    // الرأس والشرّابة
    final head = Offset(c.dx, c.dy + rad);
    _bead(canvas, head, br * 1.55, gold);
    final tassel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = gold;
    final top = head + Offset(0, br * 1.5);
    for (var k = -3; k <= 3; k++) {
      final path = Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo(top.dx + k * 4, top.dy + size.height * 0.04,
            top.dx + k * 7, top.dy + size.height * 0.09);
      canvas.drawPath(path, tassel..color = k.isEven ? gold : _darken(gold, 0.25));
    }
    canvas.drawCircle(top, 4, Paint()..color = _darken(gold, 0.3));
  }

  @override
  bool shouldRepaint(_BeadsPainter o) =>
      o.rot != rot || o.base != base || o.gold != gold || o.n != n;
}

// ====================== عدّاد رقمي ======================
class DigitalTasbih extends StatefulWidget {
  final Store s;
  const DigitalTasbih(this.s, {super.key});
  @override
  State<DigitalTasbih> createState() => _DigitalTasbihState();
}

class _DigitalTasbihState extends State<DigitalTasbih> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.s;
    final w = (MediaQuery.of(context).size.width * 0.88).clamp(260.0, 380.0).toDouble();
    const led = Color(0xFF7CFFB2);
    final dots = s.target > 0 && s.target <= 40 ? s.target : 33;
    final filled = s.target == 0
        ? s.inRound % 33
        : (s.target <= 40 ? s.inRound : (s.inRound * 33 / s.target).floor());
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: s.tap,
      child: AnimatedScale(
        scale: down ? 0.97 : 1,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: w,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF16201D), Color(0xFF0A100E)],
            ),
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: cs.tertiary, width: 3),
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(90), blurRadius: 22, offset: const Offset(0, 10))],
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 22),
                decoration: BoxDecoration(
                  color: const Color(0xFF07130F),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${s.inRound}'.padLeft(3, '0'),
                    style: TextStyle(
                      fontSize: 92,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 6,
                      color: led,
                      shadows: [Shadow(color: led.withAlpha(180), blurRadius: 18)],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < dots; i++)
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < filled ? led : Colors.white12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                s.roundDone ? 'اكتملت الجولة' : (s.target > 0 ? 'الهدف ${ar(s.target)}  •  الجولات ${ar(s.rounds)}' : 'تسبيح مفتوح'),
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ====================== شريط التاريخ والصلاة القادمة ======================
class InfoStrip extends StatefulWidget {
  final Store s;
  const InfoStrip(this.s, {super.key});
  @override
  State<InfoStrip> createState() => _InfoStripState();
}

class _InfoStripState extends State<InfoStrip> {
  Timer? _t;
  DateTime now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final h = hijriFromDate(now, adj: hijriAdjust(widget.s));
    final next = nextPrayer(widget.s, now);
    final left = next.time.difference(now);
    Widget box(IconData icon, String top, String bottom) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withAlpha(200),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.tertiary.withAlpha(110)),
            ),
            child: Row(
              children: [
                Icon(icon, color: cs.tertiary, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(top, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      Text(bottom, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    return Row(
      children: [
        box(Icons.calendar_month, '${ar(h.d)} ${hijriMonths[h.m - 1]}', '${weekdaysAr[now.weekday - 1]} • ${ar(h.y)}هـ'),
        const SizedBox(width: 10),
        box(Icons.schedule, 'صلاة ${next.name}',
            '${fmtClock(next.time)} • بعد ${ar(left.inHours)}:${ar(left.inMinutes % 60).padLeft(2, '٠')}'),
      ],
    );
  }
}
