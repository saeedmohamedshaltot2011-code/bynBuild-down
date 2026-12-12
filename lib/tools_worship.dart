import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'audio_ui.dart';
import 'hijri.dart';
import 'home.dart' show askText;
import 'notifications.dart';
import 'prayer.dart';
import 'quran.dart' show ar;
import 'store.dart';
import 'tools_common.dart';

String _hijriText(Hijri h) => '${ar(h.d)} ${hijriMonths[h.m - 1]} ${ar(h.y)}هـ';
String _gregText(DateTime d) => '${weekdaysAr[d.weekday - 1]} ${ar(d.day)} ${gregMonths[d.month - 1]} ${ar(d.year)}';

// ===================== 1) أوقات الصلاة =====================
class PrayerTimesPage extends StatefulWidget {
  final Store s;
  const PrayerTimesPage(this.s, {super.key});
  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage> {
  Timer? _t;
  DateTime now = DateTime.now();
  Store get s => widget.s;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  void _changed() {
    setState(() {});
    Notifier.schedulePrayers(s);
  }

  void _pickCity() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (var i = 0; i < cities.length; i++)
              ListTile(
                title: Text(cities[i].name),
                trailing: prayerCfg(s).city == i ? const Icon(Icons.check_circle) : null,
                onTap: () {
                  s.p.setInt('city', i);
                  Navigator.pop(ctx);
                  _changed();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _pickMethod() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          for (var i = 0; i < methods.length; i++)
            ListTile(
              title: Text(methods[i].name),
              trailing: prayerCfg(s).method == i ? const Icon(Icons.check_circle) : null,
              onTap: () {
                s.p.setInt('pmethod', i);
                Navigator.pop(ctx);
                _changed();
              },
            ),
        ],
      ),
    );
  }

  void _editOffsets() {
    final off = List<int>.from(prayerCfg(s).off);
    const names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('تعديل الدقائق'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 5; i++)
                Row(
                  children: [
                    Expanded(child: Text(names[i])),
                    IconButton(
                        onPressed: () => setD(() => off[i]--), icon: const Icon(Icons.remove_circle_outline)),
                    SizedBox(
                        width: 36,
                        child: Text(off[i] == 0 ? '٠' : (off[i] > 0 ? '+${ar(off[i])}' : '-${ar(-off[i])}'),
                            textAlign: TextAlign.center)),
                    IconButton(
                        onPressed: () => setD(() => off[i]++), icon: const Icon(Icons.add_circle_outline)),
                  ],
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                s.p.setStringList('poff', off.map((e) => '$e').toList());
                Navigator.pop(ctx);
                _changed();
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cfg = prayerCfg(s);
    final list = prayerList(s, now);
    final next = nextPrayer(s, now);
    final h = hijriFromDate(now, adj: hijriAdjust(s));
    final left = next.time.difference(now);
    final notif = s.p.getBool('pnotif') ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('أوقات الصلاة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                Text(_hijriText(h), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(_gregText(now), style: TextStyle(color: cs.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text(cities[cfg.city].name, style: TextStyle(color: cs.primary)),
              ],
            ),
          ),
          panel(
            context,
            Column(
              children: [
                Text('الصلاة القادمة: ${next.name}',
                    style: TextStyle(fontSize: 16, color: cs.onSurfaceVariant)),
                const SizedBox(height: 6),
                BigText(fmtCountdown(left), size: 44),
                const SizedBox(height: 4),
                Text(fmtClock(next.time), style: TextStyle(color: cs.primary, fontSize: 16)),
              ],
            ),
          ),
          panel(
            context,
            Column(
              children: [
                for (final p in list)
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: (p.name == next.name && p.time == next.time)
                          ? cs.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Text(p.name,
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: p.name == next.name ? FontWeight.bold : FontWeight.normal)),
                        const Spacer(),
                        Text(fmtClock(p.time), style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          panel(
            context,
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.location_city),
                  title: const Text('المدينة'),
                  subtitle: Text(cities[cfg.city].name),
                  onTap: _pickCity,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calculate_outlined),
                  title: const Text('طريقة الحساب'),
                  subtitle: Text(methods[cfg.method].name),
                  onTap: _pickMethod,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('العصر بالمذهب الحنفي'),
                  value: cfg.hanafi,
                  onChanged: (v) {
                    s.p.setBool('hanafi', v);
                    _changed();
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.tune),
                  title: const Text('تعديل الدقائق لكل صلاة'),
                  onTap: _editOffsets,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تنبيه عند دخول الوقت'),
                  subtitle: const Text('إشعار لكل صلاة'),
                  value: notif,
                  onChanged: (v) async {
                    if (v) await Notifier.requestPermission();
                    await s.p.setBool('pnotif', v);
                    _changed();
                  },
                ),
              ],
            ),
          ),
          Text('الأوقات محسوبة فلكيًا بتوقيت جهازك، وقد تختلف دقائق عن التقويم المحلي (يمكنك تعديلها).',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ===================== 2) اتجاه القبلة =====================
class QiblaPage extends StatelessWidget {
  final Store s;
  const QiblaPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = cities[prayerCfg(s).city];
    final b = qiblaBearing(c.lat, c.lng);
    final km = distanceToKaabaKm(c.lat, c.lng);
    const dirs = ['الشمال', 'الشمال الشرقي', 'الشرق', 'الجنوب الشرقي', 'الجنوب', 'الجنوب الغربي', 'الغرب', 'الشمال الغربي'];
    final dir = dirs[((b + 22.5) ~/ 45) % 8];
    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                SizedBox(
                  width: 280,
                  height: 280,
                  child: CustomPaint(painter: _DialPainter(b, cs.primary, cs.tertiary, cs.onSurface)),
                ),
                const SizedBox(height: 10),
                Text('${ar(b.round())}° من الشمال', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text('باتجاه $dir', style: TextStyle(color: cs.primary, fontSize: 16)),
                const SizedBox(height: 6),
                Text('المسافة إلى الكعبة من ${c.name}: ${ar(km.round())} كم',
                    style: TextStyle(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          panel(
            context,
            Text(
              'كيف تستخدمها: افتح تطبيق البوصلة في هاتفك، ووجّه الجهاز نحو الشمال، ثم انظر إلى السهم الذهبي، فهو اتجاه القبلة بالنسبة للشمال. يمكنك تغيير المدينة من صفحة أوقات الصلاة.',
              style: TextStyle(height: 1.7, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  final double bearing;
  final Color primary, gold, ink;
  _DialPainter(this.bearing, this.primary, this.gold, this.ink);

  void _label(Canvas canvas, String t, Offset o, Color c) {
    final tp = TextPainter(
      text: TextSpan(text: t, style: TextStyle(color: c, fontSize: 16, fontWeight: FontWeight.bold)),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    canvas.drawCircle(c, r, Paint()..color = primary.withAlpha(25));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = primary);
    for (var i = 0; i < 36; i++) {
      final a = i * pi / 18;
      final len = i % 3 == 0 ? 14.0 : 7.0;
      canvas.drawLine(
        c + Offset(sin(a), -cos(a)) * (r - len),
        c + Offset(sin(a), -cos(a)) * r,
        Paint()
          ..strokeWidth = 1.5
          ..color = primary.withAlpha(180),
      );
    }
    _label(canvas, 'ش', c + Offset(0, -(r - 30)), ink);
    _label(canvas, 'ق', c + Offset(r - 30, 0), ink);
    _label(canvas, 'ج', c + Offset(0, r - 30), ink);
    _label(canvas, 'غ', c + Offset(-(r - 30), 0), ink);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(bearing * pi / 180);
    final arrow = Path()
      ..moveTo(0, -(r - 42))
      ..lineTo(14, 0)
      ..lineTo(0, 12)
      ..lineTo(-14, 0)
      ..close();
    canvas.drawPath(arrow, Paint()..color = gold);
    canvas.drawPath(
        arrow,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = primary);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -(r - 52)), width: 16, height: 16),
        Paint()..color = Colors.black87);
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -(r - 52)), width: 16, height: 4),
        Paint()..color = gold);
    canvas.restore();
    canvas.drawCircle(c, 5, Paint()..color = primary);
  }

  @override
  bool shouldRepaint(_DialPainter o) => o.bearing != bearing;
}

// ===================== 3) الإمساكية الشهرية =====================
class ImsakiaPage extends StatefulWidget {
  final Store s;
  const ImsakiaPage(this.s, {super.key});
  @override
  State<ImsakiaPage> createState() => _ImsakiaPageState();
}

class _ImsakiaPageState extends State<ImsakiaPage> {
  late int y, m;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    y = n.year;
    m = n.month;
  }

  void _move(int d) {
    setState(() {
      m += d;
      if (m > 12) {
        m = 1;
        y++;
      }
      if (m < 1) {
        m = 12;
        y--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final days = DateTime(y, m + 1, 0).day;
    final today = DateTime.now();
    final rows = <DataRow>[];
    for (var d = 1; d <= days; d++) {
      final date = DateTime(y, m, d);
      final l = prayerList(widget.s, date);
      final h = hijriFromDate(date, adj: hijriAdjust(widget.s));
      final isToday = date.year == today.year && date.month == today.month && date.day == today.day;
      rows.add(DataRow(
        color: isToday ? WidgetStatePropertyAll(Theme.of(context).colorScheme.primaryContainer) : null,
        cells: [
          DataCell(Text(ar(d))),
          DataCell(Text('${ar(h.d)}/${ar(h.m)}')),
          for (final p in l) DataCell(Text(fmtClock(p.time).replaceAll(' ص', '').replaceAll(' م', ''))),
        ],
      ));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('الإمساكية الشهرية')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(onPressed: () => _move(-1), icon: const Icon(Icons.chevron_right)),
              Text('${gregMonths[m - 1]} ${ar(y)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => _move(1), icon: const Icon(Icons.chevron_left)),
            ],
          ),
          Text('المدينة: ${cities[prayerCfg(widget.s).city].name}',
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.primary)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 14,
              headingRowHeight: 40,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 38,
              columns: const [
                DataColumn(label: Text('اليوم')),
                DataColumn(label: Text('هجري')),
                DataColumn(label: Text('الفجر\nالإمساك')),
                DataColumn(label: Text('الشروق')),
                DataColumn(label: Text('الظهر')),
                DataColumn(label: Text('العصر')),
                DataColumn(label: Text('المغرب\nالإفطار')),
                DataColumn(label: Text('العشاء')),
              ],
              rows: rows,
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== شبكة الشهر الهجري (للتقويم والصيام) =====================
class HijriMonthGrid extends StatelessWidget {
  final int y, m, adj;
  final Set<String> marked;
  final void Function(DateTime)? onTap;
  const HijriMonthGrid(this.y, this.m, this.adj, {this.marked = const {}, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final first = dateFromHijri(y, m, 1, adj: adj);
    final len = hijriMonthLength(y, m);
    final startCol = (first.weekday + 1) % 7;
    final rows = ((startCol + len) / 7).ceil();
    final now = DateTime.now();
    const heads = ['سبت', 'أحد', 'إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة'];
    return Column(
      children: [
        Row(
          children: [
            for (final hd in heads)
              Expanded(
                child: Text(hd,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: cs.primary, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 6),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.85,
          children: [
            for (var i = 0; i < rows * 7; i++)
              Builder(builder: (context) {
                final day = i - startCol + 1;
                if (day < 1 || day > len) return const SizedBox.shrink();
                final date = dateFromHijri(y, m, day, adj: adj);
                final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
                final mk = marked.contains(dkey(date));
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onTap == null ? null : () => onTap!(date),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: mk ? cs.primary : (isToday ? cs.primaryContainer : Colors.transparent),
                      borderRadius: BorderRadius.circular(12),
                      border: isToday ? Border.all(color: cs.tertiary, width: 1.5) : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(ar(day),
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: mk ? cs.onPrimary : cs.onSurface)),
                        Text(ar(date.day),
                            style: TextStyle(
                                fontSize: 9, color: mk ? cs.onPrimary : cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ],
    );
  }
}

// ===================== 4) التقويم الهجري =====================
class HijriCalendarPage extends StatefulWidget {
  final Store s;
  const HijriCalendarPage(this.s, {super.key});
  @override
  State<HijriCalendarPage> createState() => _HijriCalendarPageState();
}

class _HijriCalendarPageState extends State<HijriCalendarPage> {
  late int y, m;

  @override
  void initState() {
    super.initState();
    final h = hijriFromDate(DateTime.now(), adj: hijriAdjust(widget.s));
    y = h.y;
    m = h.m;
  }

  void _move(int d) {
    setState(() {
      m += d;
      if (m > 12) {
        m = 1;
        y++;
      }
      if (m < 1) {
        m = 12;
        y--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final adj = hijriAdjust(widget.s);
    final now = DateTime.now();
    final h = hijriFromDate(now, adj: adj);
    return Scaffold(
      appBar: AppBar(title: const Text('التقويم الهجري')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                Text('اليوم', style: TextStyle(color: cs.onSurfaceVariant)),
                Text(_hijriText(h), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text(_gregText(now), style: TextStyle(color: cs.primary)),
              ],
            ),
          ),
          panel(
            context,
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(onPressed: () => _move(-1), icon: const Icon(Icons.chevron_right)),
                    Text('${hijriMonths[m - 1]} ${ar(y)}هـ',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => _move(1), icon: const Icon(Icons.chevron_left)),
                  ],
                ),
                HijriMonthGrid(y, m, adj),
              ],
            ),
          ),
          panel(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تصحيح رؤية الهلال', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('التقويم محسوب حسابيًا وقد يختلف يومًا عن رؤية بلدك، فصحّحه هنا.',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final a in [-2, -1, 0, 1, 2])
                      ChoiceChip(
                        label: Text(a == 0 ? 'بدون' : (a > 0 ? '+${ar(a)}' : '-${ar(-a)}')),
                        selected: adj == a,
                        onSelected: (_) {
                          widget.s.p.setInt('hadj', a);
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== 5) محوّل التاريخ =====================
class ConverterPage extends StatefulWidget {
  final Store s;
  const ConverterPage(this.s, {super.key});
  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  DateTime date = DateTime.now();
  final dCtl = TextEditingController(text: '1');
  final yCtl = TextEditingController(text: '1448');
  int hm = 1;
  String? res;

  @override
  void dispose() {
    dCtl.dispose();
    yCtl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final adj = hijriAdjust(widget.s);
    final h = hijriFromDate(date, adj: adj);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('محوّل التاريخ'),
          bottom: TabBar(
            labelColor: barFg(context),
            unselectedLabelColor: barFg(context).withAlpha(170),
            indicatorColor: cs.tertiary,
            tabs: const [Tab(text: 'ميلادي ← هجري'), Tab(text: 'هجري ← ميلادي')],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                panel(
                  context,
                  Column(
                    children: [
                      Text(_gregText(date), style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final d = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(1900),
                              lastDate: DateTime(2100));
                          if (d != null) setState(() => date = d);
                        },
                        icon: const Icon(Icons.event),
                        label: const Text('اختر التاريخ'),
                      ),
                      const SizedBox(height: 16),
                      Text('يوافق', style: TextStyle(color: cs.onSurfaceVariant)),
                      Text(_hijriText(h),
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: cs.primary)),
                    ],
                  ),
                ),
              ],
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                panel(
                  context,
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: dCtl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'اليوم', border: OutlineInputBorder()),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<int>(
                              value: hm,
                              decoration: const InputDecoration(
                                  labelText: 'الشهر', border: OutlineInputBorder()),
                              items: [
                                for (var i = 1; i <= 12; i++)
                                  DropdownMenuItem(value: i, child: Text(hijriMonths[i - 1])),
                              ],
                              onChanged: (v) => setState(() => hm = v ?? 1),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: yCtl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                  labelText: 'السنة', border: OutlineInputBorder()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () {
                          final d = int.tryParse(dCtl.text.trim());
                          final y = int.tryParse(yCtl.text.trim());
                          if (d == null || y == null || d < 1 || d > 30 || y < 1) {
                            setState(() => res = 'أدخل تاريخًا صحيحًا');
                            return;
                          }
                          setState(() => res = _gregText(dateFromHijri(y, hm, d, adj: adj)));
                        },
                        child: const Text('تحويل'),
                      ),
                      if (res != null) ...[
                        const SizedBox(height: 14),
                        Text(res!,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.primary)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ===================== 6) المناسبات الإسلامية =====================
class OccasionsPage extends StatelessWidget {
  final Store s;
  const OccasionsPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final adj = hijriAdjust(s);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final hy = hijriFromDate(now, adj: adj).y;
    const ev = [
      ('رأس السنة الهجرية', 1, 1),
      ('يوم عاشوراء', 1, 10),
      ('المولد النبوي الشريف', 3, 12),
      ('ليلة الإسراء والمعراج', 7, 27),
      ('ليلة النصف من شعبان', 8, 15),
      ('بداية شهر رمضان', 9, 1),
      ('ليلة السابع والعشرين من رمضان', 9, 27),
      ('عيد الفطر', 10, 1),
      ('يوم عرفة', 12, 9),
      ('عيد الأضحى', 12, 10),
    ];
    final items = <(String, DateTime)>[];
    for (final e in ev) {
      var d = dateFromHijri(hy, e.$2, e.$3, adj: adj);
      if (d.isBefore(today)) d = dateFromHijri(hy + 1, e.$2, e.$3, adj: adj);
      items.add((e.$1, d));
    }
    items.sort((a, b) => a.$2.compareTo(b.$2));
    return Scaffold(
      appBar: AppBar(title: const Text('المناسبات الإسلامية')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final it in items)
            panel(
              context,
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(it.$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(_gregText(it.$2), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: cs.primaryContainer, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      it.$2.difference(today).inDays == 0
                          ? 'اليوم'
                          : '${ar(it.$2.difference(today).inDays)} يوم',
                      style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer),
                    ),
                  ),
                ],
              ),
            ),
          Text('التواريخ حسابية تقريبية وقد تختلف يومًا بحسب الرؤية.',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ===================== 7) متتبّع الصلوات =====================
class PrayerTrackerPage extends StatefulWidget {
  final Store s;
  const PrayerTrackerPage(this.s, {super.key});
  @override
  State<PrayerTrackerPage> createState() => _PrayerTrackerPageState();
}

class _PrayerTrackerPageState extends State<PrayerTrackerPage> {
  DateTime day = DateTime.now();
  late Map<String, dynamic> log;
  static const names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء', 'السنن الرواتب', 'الوتر', 'الضحى'];

  @override
  void initState() {
    super.initState();
    log = getMap(widget.s, 'ptrack');
  }

  int mask(DateTime d) => (log[dkey(d)] as int?) ?? 0;

  void _toggle(int bit) {
    final k = dkey(day);
    final v = mask(day) ^ (1 << bit);
    setState(() => log[k] = v);
    setMap(widget.s, 'ptrack', log);
  }

  int _count(int m) {
    var c = 0;
    for (var i = 0; i < 5; i++) {
      if (m & (1 << i) != 0) c++;
    }
    return c;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final today = DateTime.now();
    var streak = 0;
    var d = DateTime(today.year, today.month, today.day);
    while (_count(mask(d)) == 5) {
      streak++;
      d = d.subtract(const Duration(days: 1));
    }
    var full30 = 0;
    for (var i = 0; i < 30; i++) {
      if (_count(mask(today.subtract(Duration(days: i)))) == 5) full30++;
    }
    final m = mask(day);
    return Scaffold(
      appBar: AppBar(title: const Text('متتبّع الصلوات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _stat('أيام متتالية', streak, cs),
                _stat('كاملة آخر ٣٠ يومًا', full30, cs),
              ],
            ),
          ),
          panel(
            context,
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                        onPressed: () => setState(() => day = day.subtract(const Duration(days: 1))),
                        icon: const Icon(Icons.chevron_right)),
                    Text(_gregText(day), style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                        onPressed: () => setState(() => day = day.add(const Duration(days: 1))),
                        icon: const Icon(Icons.chevron_left)),
                  ],
                ),
                for (var i = 0; i < names.length; i++)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(names[i]),
                    value: m & (1 << i) != 0,
                    onChanged: (_) => _toggle(i),
                  ),
              ],
            ),
          ),
          panel(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('آخر ١٤ يومًا', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var i = 13; i >= 0; i--)
                      Builder(builder: (context) {
                        final dd = today.subtract(Duration(days: i));
                        final c = _count(mask(dd));
                        return Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c == 5
                                ? cs.primary
                                : (c > 0 ? cs.primary.withAlpha(60 + c * 20) : cs.outlineVariant.withAlpha(120)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(ar(c),
                              style: TextStyle(
                                  fontSize: 12, color: c == 5 ? cs.onPrimary : cs.onSurface)),
                        );
                      }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String l, int v, ColorScheme cs) => Column(
        children: [
          Text(ar(v), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          Text(l, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ],
      );
}

// ===================== 8) متتبّع الصيام =====================
class FastingPage extends StatefulWidget {
  final Store s;
  const FastingPage(this.s, {super.key});
  @override
  State<FastingPage> createState() => _FastingPageState();
}

class _FastingPageState extends State<FastingPage> {
  late int y, m;
  late Set<String> fasted;

  @override
  void initState() {
    super.initState();
    final h = hijriFromDate(DateTime.now(), adj: hijriAdjust(widget.s));
    y = h.y;
    m = h.m;
    fasted = getList(widget.s, 'fast').toSet();
  }

  void _move(int d) {
    setState(() {
      m += d;
      if (m > 12) {
        m = 1;
        y++;
      }
      if (m < 1) {
        m = 12;
        y--;
      }
    });
  }

  void _toggle(DateTime d) {
    final k = dkey(d);
    setState(() {
      if (!fasted.add(k)) fasted.remove(k);
    });
    widget.s.p.setStringList('fast', fasted.toList());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final adj = hijriAdjust(widget.s);
    var inMonth = 0;
    final len = hijriMonthLength(y, m);
    for (var d = 1; d <= len; d++) {
      if (fasted.contains(dkey(dateFromHijri(y, m, d, adj: adj)))) inMonth++;
    }
    final now = DateTime.now();
    final h = hijriFromDate(now, adj: adj);
    final tips = <String>[];
    if (now.weekday == 1 || now.weekday == 4) tips.add('اليوم ${weekdaysAr[now.weekday - 1]}: يُستحب صيامه');
    if (h.d >= 13 && h.d <= 15) tips.add('من الأيام البيض: يُستحب صيامها');
    if (h.m == 12 && h.d == 9) tips.add('يوم عرفة: صيامه يكفّر سنتين');
    if (h.m == 1 && (h.d == 9 || h.d == 10)) tips.add('من أيام عاشوراء: يُستحب صيامها');
    if (h.m == 9) tips.add('شهر رمضان: الصيام فرض');
    return Scaffold(
      appBar: AppBar(title: const Text('متتبّع الصيام')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(children: [
                  Text(ar(inMonth), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text('هذا الشهر', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ]),
                Column(children: [
                  Text(ar(fasted.length), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                  Text('الإجمالي', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                ]),
              ],
            ),
          ),
          if (tips.isNotEmpty)
            panel(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final t in tips) Text('• $t', style: const TextStyle(height: 1.8))],
              ),
            ),
          panel(
            context,
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(onPressed: () => _move(-1), icon: const Icon(Icons.chevron_right)),
                    Text('${hijriMonths[m - 1]} ${ar(y)}هـ',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    IconButton(onPressed: () => _move(1), icon: const Icon(Icons.chevron_left)),
                  ],
                ),
                Text('اضغط على اليوم الذي صمته', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                const SizedBox(height: 8),
                HijriMonthGrid(y, m, adj, marked: fasted, onTap: _toggle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== 9) حاسبة الزكاة =====================
class ZakatPage extends StatefulWidget {
  final Store s;
  const ZakatPage(this.s, {super.key});
  @override
  State<ZakatPage> createState() => _ZakatPageState();
}

class _ZakatPageState extends State<ZakatPage> {
  final price = TextEditingController();
  final cash = TextEditingController();
  final gold = TextEditingController();
  final trade = TextEditingController();
  final debt = TextEditingController();
  String? result;

  @override
  void dispose() {
    price.dispose();
    cash.dispose();
    gold.dispose();
    trade.dispose();
    debt.dispose();
    super.dispose();
  }

  Widget _f(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  void _calc() {
    final p = parseNum(price.text) ?? 0;
    final net = (parseNum(cash.text) ?? 0) +
        (parseNum(gold.text) ?? 0) +
        (parseNum(trade.text) ?? 0) -
        (parseNum(debt.text) ?? 0);
    if (p <= 0) {
      setState(() => result = 'أدخل سعر جرام الذهب عيار ٢٤ لحساب النصاب.');
      return;
    }
    final nisab = 85 * p;
    if (net < nisab) {
      setState(() => result =
          'صافي مالك ${ar(net.round())} أقل من النصاب (${ar(nisab.round())})، فلا زكاة عليك الآن.');
    } else {
      setState(() => result =
          'صافي مالك ${ar(net.round())} بلغ النصاب (${ar(nisab.round())}).\nمقدار الزكاة (٢٫٥٪): ${ar((net * 0.025).round())}\nبشرط مرور سنة هجرية كاملة على المال.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('حاسبة الزكاة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                _f(price, 'سعر جرام الذهب عيار ٢٤ (بعملتك)'),
                _f(cash, 'النقد والأرصدة'),
                _f(gold, 'قيمة الذهب والفضة المدّخرة'),
                _f(trade, 'قيمة عروض التجارة'),
                _f(debt, 'الديون المستحقة عليك'),
                SizedBox(width: double.infinity, child: FilledButton(onPressed: _calc, child: const Text('احسب الزكاة'))),
              ],
            ),
          ),
          if (result != null)
            panel(context, Text(result!, style: TextStyle(fontSize: 16, height: 1.8, color: cs.primary))),
          Text('النصاب = ٨٥ جرام ذهب عيار ٢٤. استشر أهل العلم في الحالات الخاصة.',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ===================== 10) قيام الليل =====================
class QiyamPage extends StatelessWidget {
  final Store s;
  const QiyamPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final todayList = prayerList(s, now);
    DateTime start, end;
    if (now.isBefore(todayList[0].time)) {
      start = prayerList(s, now.subtract(const Duration(days: 1)))[4].time;
      end = todayList[0].time;
    } else {
      start = todayList[4].time;
      end = prayerList(s, now.add(const Duration(days: 1)))[0].time;
    }
    final len = end.difference(start);
    final mid = start.add(Duration(seconds: len.inSeconds ~/ 2));
    final third = start.add(Duration(seconds: len.inSeconds * 2 ~/ 3));
    Widget row(String l, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [Text(l, style: const TextStyle(fontSize: 16)), const Spacer(), Text(v, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cs.primary))]),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('وقت قيام الليل')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                row('بداية الليل (المغرب)', fmtClock(start)),
                row('منتصف الليل', fmtClock(mid)),
                row('بداية الثلث الأخير', fmtClock(third)),
                row('نهاية الليل (الفجر)', fmtClock(end)),
                row('طول الليل', '${ar(len.inHours)} س ${ar(len.inMinutes % 60)} د'),
              ],
            ),
          ),
          panel(
            context,
            Text(
              'الثلث الأخير من الليل وقت نزول الله تعالى إلى السماء الدنيا، فاغتنمه بالدعاء والاستغفار والصلاة.',
              style: TextStyle(height: 1.8, color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== 11) عدّاد الإفطار والإمساك =====================
class IftarPage extends StatefulWidget {
  final Store s;
  const IftarPage(this.s, {super.key});
  @override
  State<IftarPage> createState() => _IftarPageState();
}

class _IftarPageState extends State<IftarPage> {
  Timer? _t;
  DateTime now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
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
    final today = prayerList(widget.s, now);
    final fajr = today[0].time, maghrib = today[4].time;
    String label;
    DateTime target;
    if (now.isBefore(fajr)) {
      label = 'المتبقي على الإمساك (أذان الفجر)';
      target = fajr;
    } else if (now.isBefore(maghrib)) {
      label = 'المتبقي على الإفطار (أذان المغرب)';
      target = maghrib;
    } else {
      label = 'المتبقي على الإمساك (أذان الفجر)';
      target = prayerList(widget.s, now.add(const Duration(days: 1)))[0].time;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('عدّاد الإفطار والسحور')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                Text(label, style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant)),
                const SizedBox(height: 12),
                BigText(fmtCountdown(target.difference(now)), size: 52),
              ],
            ),
          ),
          panel(
            context,
            Column(
              children: [
                Row(children: [const Text('الإمساك (الفجر)'), const Spacer(), Text(fmtClock(fajr), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
                const Divider(),
                Row(children: [const Text('الإفطار (المغرب)'), const Spacer(), Text(fmtClock(maghrib), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))]),
              ],
            ),
          ),
          panel(
            context,
            Text('دعاء الإفطار: «ذهب الظمأ وابتلت العروق وثبت الأجر إن شاء الله».',
                style: TextStyle(height: 1.8, color: cs.primary)),
          ),
        ],
      ),
    );
  }
}
