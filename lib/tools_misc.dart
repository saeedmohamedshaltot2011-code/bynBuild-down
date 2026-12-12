import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_ui.dart';
import 'home.dart' show askText;
import 'hijri.dart';
import 'notifications.dart';
import 'quran.dart' show ar;
import 'store.dart';
import 'tools_common.dart';

// ===================== 21) عدّادات مخصّصة =====================
class CountersPage extends StatefulWidget {
  final Store s;
  const CountersPage(this.s, {super.key});
  @override
  State<CountersPage> createState() => _CountersPageState();
}

class _CountersPageState extends State<CountersPage> {
  late List<dynamic> items;

  @override
  void initState() {
    super.initState();
    items = getJsonList(widget.s, 'ctrs');
  }

  void _save() {
    setJsonList(widget.s, 'ctrs', items);
    setState(() {});
  }

  Future<void> _add() async {
    final n = await askText(context, 'اسم العدّاد', 'مثال: الصلاة على النبي');
    if (n == null || n.isEmpty) return;
    items.add({'n': n, 'c': 0});
    _save();
  }

  void _bump(int i, int d) {
    final c = ((items[i]['c'] as int?) ?? 0) + d;
    items[i]['c'] = c < 0 ? 0 : c;
    if (widget.s.haptic) HapticFeedback.lightImpact();
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('عدّادات مخصّصة')),
      floatingActionButton:
          FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
      body: items.isEmpty
          ? Center(child: Text('أضف عدّادًا بزر +', style: TextStyle(color: cs.onSurfaceVariant)))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: items.length,
              itemBuilder: (_, i) => panel(
                context,
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text('${items[i]['n']}',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                        IconButton(
                          tooltip: 'تصفير',
                          onPressed: () {
                            items[i]['c'] = 0;
                            _save();
                          },
                          icon: const Icon(Icons.restart_alt),
                        ),
                        IconButton(
                          tooltip: 'حذف',
                          onPressed: () {
                            items.removeAt(i);
                            _save();
                          },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        IconButton.filledTonal(
                            onPressed: () => _bump(i, -1), icon: const Icon(Icons.remove)),
                        Expanded(child: BigText(ar((items[i]['c'] as int?) ?? 0), size: 38)),
                        IconButton.filled(onPressed: () => _bump(i, 1), icon: const Icon(Icons.add)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// ===================== 22) المؤقّت وساعة الإيقاف =====================
class TimerPage extends StatefulWidget {
  final Store s;
  const TimerPage(this.s, {super.key});
  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  Timer? _t;
  final sw = Stopwatch();
  int total = 300, left = 300;
  bool running = false;

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  String _fmt(int secs) {
    final h = secs ~/ 3600, m = (secs % 3600) ~/ 60, s = secs % 60;
    return '${h > 0 ? '${ar(h)}:' : ''}${ar(m).padLeft(2, '٠')}:${ar(s).padLeft(2, '٠')}';
  }

  void _startTimer() {
    _t?.cancel();
    setState(() => running = true);
    _t = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => left--);
      if (left <= 0) {
        t.cancel();
        setState(() {
          running = false;
          left = 0;
        });
        if (widget.s.soundOn) widget.s.sfx.complete(widget.s.volume);
        HapticFeedback.heavyImpact();
      }
    });
  }

  void _stopTimer() {
    _t?.cancel();
    setState(() => running = false);
  }

  void _startSw() {
    sw.start();
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
    setState(() => running = true);
  }

  void _stopSw() {
    sw.stop();
    _t?.cancel();
    setState(() => running = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المؤقّت'),
          bottom: TabBar(
            labelColor: barFg(context),
            unselectedLabelColor: barFg(context).withAlpha(170),
            indicatorColor: cs.tertiary,
            onTap: (_) {
              _t?.cancel();
              setState(() => running = false);
            },
            tabs: const [Tab(text: 'مؤقّت تنازلي'), Tab(text: 'ساعة إيقاف')],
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
                      BigText(_fmt(left), size: 56),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: total == 0 ? 0 : (total - left) / total, minHeight: 8),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final m in [1, 3, 5, 10, 15, 30, 60])
                            ChoiceChip(
                              label: Text('${ar(m)} د'),
                              selected: total == m * 60,
                              onSelected: running
                                  ? null
                                  : (_) => setState(() {
                                        total = m * 60;
                                        left = total;
                                      }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: running ? _stopTimer : (left > 0 ? _startTimer : null),
                            icon: Icon(running ? Icons.pause : Icons.play_arrow),
                            label: Text(running ? 'إيقاف' : 'ابدأ'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () {
                              _stopTimer();
                              setState(() => left = total);
                            },
                            child: const Text('إعادة'),
                          ),
                        ],
                      ),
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
                      BigText(
                          '${_fmt(sw.elapsed.inSeconds)}٫${ar((sw.elapsedMilliseconds % 1000) ~/ 100)}',
                          size: 52),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: running ? _stopSw : _startSw,
                            icon: Icon(running ? Icons.pause : Icons.play_arrow),
                            label: Text(running ? 'إيقاف' : 'ابدأ'),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton(
                            onPressed: () {
                              _stopSw();
                              sw.reset();
                              setState(() {});
                            },
                            child: const Text('تصفير'),
                          ),
                        ],
                      ),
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

// ===================== 23) الملاحظات =====================
class NotesPage extends StatefulWidget {
  final Store s;
  const NotesPage(this.s, {super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  late List<dynamic> notes;

  @override
  void initState() {
    super.initState();
    notes = getJsonList(widget.s, 'notes');
  }

  void _save() {
    setJsonList(widget.s, 'notes', notes);
    setState(() {});
  }

  Future<void> _edit(int? i) async {
    final ctl = TextEditingController(text: i == null ? '' : '${notes[i]['t']}');
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(i == null ? 'ملاحظة جديدة' : 'تعديل الملاحظة'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLines: 7,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctl.text.trim()), child: const Text('حفظ')),
        ],
      ),
    );
    ctl.dispose();
    if (r == null || r.isEmpty) return;
    final d = DateTime.now();
    if (i == null) {
      notes.insert(0, {'t': r, 'd': '${d.year}/${d.month}/${d.day}'});
    } else {
      notes[i]['t'] = r;
    }
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('الملاحظات')),
      floatingActionButton: FloatingActionButton(onPressed: () => _edit(null), child: const Icon(Icons.add)),
      body: notes.isEmpty
          ? Center(child: Text('لا ملاحظات بعد', style: TextStyle(color: cs.onSurfaceVariant)))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: notes.length,
              itemBuilder: (_, i) => Dismissible(
                key: ValueKey('${notes[i]['t']}$i'),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red.withAlpha(160),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.only(left: 20),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) {
                  notes.removeAt(i);
                  _save();
                },
                child: InkWell(
                  onTap: () => _edit(i),
                  child: panel(
                    context,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${notes[i]['t']}', style: const TextStyle(height: 1.7)),
                        const SizedBox(height: 6),
                        Text('${notes[i]['d'] ?? ''}',
                            style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

// ===================== 24) الإنجازات =====================
class AchievementsPage extends StatelessWidget {
  final Store s;
  const AchievementsPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    var strong = 0;
    s.mem.forEach((k, v) {
      if (v.isNotEmpty && v[0] >= 2) strong++;
    });
    final ptrack = getMap(s, 'ptrack');
    var fullDays = 0;
    ptrack.forEach((k, v) {
      if (v is int && (v & 31) == 31) fullDays++;
    });
    final fasts = getList(s, 'fast').length;
    final quiz = s.p.getInt('qbest') ?? 0;
    final bk = getList(s, 'bkm').length;
    final items = <(String, String, int, int, IconData)>[
      ('مسبّح مبتدئ', 'سبّح ١٠٠ تسبيحة', s.total, 100, Icons.touch_app),
      ('مسبّح مواظب', 'سبّح ١٬٠٠٠ تسبيحة', s.total, 1000, Icons.touch_app),
      ('من الذاكرين', 'سبّح ١٠٬٠٠٠ تسبيحة', s.total, 10000, Icons.auto_awesome),
      ('حافظ ناشئ', '١٠ آيات متقنة', strong, 10, Icons.psychology),
      ('حافظ مجتهد', '١٠٠ آية متقنة', strong, 100, Icons.psychology),
      ('حافظ متقن', '٥٠٠ آية متقنة', strong, 500, Icons.workspace_premium),
      ('مواظب على الصلاة', '٧ أيام صلوات كاملة', fullDays, 7, Icons.access_time),
      ('ثابت على الصلاة', '٣٠ يومًا صلوات كاملة', fullDays, 30, Icons.verified),
      ('صائم', 'صم ١٠ أيام مسجّلة', fasts, 10, Icons.no_food),
      ('كثير الصيام', 'صم ٥٠ يومًا مسجّلة', fasts, 50, Icons.no_food),
      ('فارس الاختبار', 'أجب ١٠ من ١٠ في اختبار', quiz, 10, Icons.quiz),
      ('قارئ منظّم', 'أضف ٥ علامات مرجعية', bk, 5, Icons.bookmark),
      ('ورد اليوم', 'أتمم وردك اليوم', s.wirdDone ? 1 : 0, 1, Icons.menu_book),
    ];
    final got = items.where((e) => e.$3 >= e.$4).length;
    return Scaffold(
      appBar: AppBar(title: const Text('الإنجازات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                BigText('${ar(got)} / ${ar(items.length)}', size: 40),
                Text('أوسمة محقّقة', style: TextStyle(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          for (final e in items)
            panel(
              context,
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: e.$3 >= e.$4 ? cs.tertiary : cs.outlineVariant.withAlpha(120),
                    ),
                    child: Icon(e.$5, color: e.$3 >= e.$4 ? cs.onTertiary : cs.onSurfaceVariant),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.$1, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(e.$2, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: (e.$3 / e.$4).clamp(0.0, 1.0).toDouble(),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${ar(e.$3 > e.$4 ? e.$4 : e.$3)}/${ar(e.$4)}', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ===================== 25) أدوات الأرقام والنص =====================
class TextToolPage extends StatefulWidget {
  const TextToolPage({super.key});
  @override
  State<TextToolPage> createState() => _TextToolPageState();
}

class _TextToolPageState extends State<TextToolPage> {
  final ctl = TextEditingController();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  String _toArabic(String t) {
    const w = '0123456789';
    const a = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in t.split('')) {
      final i = w.indexOf(ch);
      b.write(i >= 0 ? a[i] : ch);
    }
    return b.toString();
  }

  String _toWestern(String t) {
    const w = '0123456789';
    const a = '٠١٢٣٤٥٦٧٨٩';
    final b = StringBuffer();
    for (final ch in t.split('')) {
      final i = a.indexOf(ch);
      b.write(i >= 0 ? w[i] : ch);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = ctl.text;
    final words = t.trim().isEmpty ? 0 : t.trim().split(RegExp(r'\s+')).length;
    return Scaffold(
      appBar: AppBar(title: const Text('أدوات الأرقام والنص')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                TextField(
                  controller: ctl,
                  maxLines: 6,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                      hintText: 'اكتب أو الصق نصًا هنا', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 10),
                Text('الأحرف: ${ar(t.length)}   الكلمات: ${ar(words)}   الأسطر: ${ar(t.isEmpty ? 0 : t.split('\n').length)}',
                    style: TextStyle(color: cs.primary)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                        onPressed: () => setState(() => ctl.text = _toArabic(ctl.text)),
                        child: const Text('أرقام هندية ٣٢١')),
                    OutlinedButton(
                        onPressed: () => setState(() => ctl.text = _toWestern(ctl.text)),
                        child: const Text('أرقام غربية 123')),
                    FilledButton(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: ctl.text));
                          snack(context, 'تم النسخ');
                        },
                        child: const Text('نسخ')),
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

// ===================== 26) تذكيرات الأذكار =====================
class RemindersPage extends StatefulWidget {
  final Store s;
  const RemindersPage(this.s, {super.key});
  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  static const defs = [
    ('morning', 21, 'أذكار الصباح', 'ابدأ يومك بذكر الله', 5, 30, null),
    ('evening', 22, 'أذكار المساء', 'حان وقت أذكار المساء', 17, 30, null),
    ('sleep', 23, 'أذكار النوم', 'لا تنس أذكار النوم', 22, 0, null),
    ('kahf', 24, 'سورة الكهف', 'اليوم الجمعة، اقرأ سورة الكهف', 10, 0, 5),
  ];

  Store get s => widget.s;

  Future<void> _apply(int i) async {
    final d = defs[i];
    final on = s.p.getBool('rem_${d.$1}_on') ?? false;
    if (!on) {
      await Notifier.cancel(d.$2);
      return;
    }
    await Notifier.daily(d.$2, d.$3, d.$4, s.p.getInt('rem_${d.$1}_h') ?? d.$5,
        s.p.getInt('rem_${d.$1}_m') ?? d.$6,
        weekday: d.$7);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تذكيرات الأذكار')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (var i = 0; i < defs.length; i++)
            Builder(builder: (context) {
              final d = defs[i];
              final on = s.p.getBool('rem_${d.$1}_on') ?? false;
              final h = s.p.getInt('rem_${d.$1}_h') ?? d.$5;
              final m = s.p.getInt('rem_${d.$1}_m') ?? d.$6;
              return panel(
                context,
                Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(d.$3, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(d.$7 == null ? 'كل يوم' : 'كل جمعة'),
                      value: on,
                      onChanged: (v) async {
                        if (v) await Notifier.requestPermission();
                        await s.p.setBool('rem_${d.$1}_on', v);
                        await _apply(i);
                        setState(() {});
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.alarm),
                      title: Text('${ar(h % 12 == 0 ? 12 : h % 12)}:${ar(m).padLeft(2, '٠')} ${h < 12 ? 'ص' : 'م'}'),
                      onTap: () async {
                        final t = await showTimePicker(
                            context: context, initialTime: TimeOfDay(hour: h, minute: m));
                        if (t == null) return;
                        await s.p.setInt('rem_${d.$1}_h', t.hour);
                        await s.p.setInt('rem_${d.$1}_m', t.minute);
                        await _apply(i);
                        setState(() {});
                      },
                    ),
                  ],
                ),
              );
            }),
          Text('تصلك التذكيرات كإشعارات في الأوقات التي تختارها.',
              style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

// ===================== 27) إحصائيات التسبيح =====================
class TasbihStatsPage extends StatelessWidget {
  final Store s;
  const TasbihStatsPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final entries = s.counts.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final mx = entries.isEmpty ? 1 : entries.first.value;
    return Scaffold(
      appBar: AppBar(title: const Text('إحصائيات التسبيح')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(children: [
                  BigText(ar(s.today), size: 32),
                  Text('اليوم', style: TextStyle(color: cs.onSurfaceVariant)),
                ]),
                Column(children: [
                  BigText(ar(s.total), size: 32),
                  Text('الإجمالي', style: TextStyle(color: cs.onSurfaceVariant)),
                ]),
              ],
            ),
          ),
          sectionTitle(context, 'الأكثر تسبيحًا'),
          if (entries.isEmpty)
            Text('لم تبدأ التسبيح بعد.', style: TextStyle(color: cs.onSurfaceVariant)),
          for (final e in entries.take(15))
            panel(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.key, style: const TextStyle(fontFamily: quranFont, fontSize: 18, height: 1.7)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: e.value / mx,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(ar(e.value), style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary)),
                    ],
                  ),
                ],
              ),
              padding: const EdgeInsets.all(12),
            ),
        ],
      ),
    );
  }
}

// ===================== 29) عادات يومية =====================
class HabitsPage extends StatefulWidget {
  final Store s;
  const HabitsPage(this.s, {super.key});
  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  late Map<String, dynamic> habits;

  @override
  void initState() {
    super.initState();
    habits = getMap(widget.s, 'habits');
  }

  void _save() {
    setMap(widget.s, 'habits', habits);
    setState(() {});
  }

  List<String> _days(String name) => List<String>.from((habits[name] as List?) ?? []);

  Future<void> _add() async {
    final n = await askText(context, 'عادة جديدة', 'مثال: قراءة الكهف، الصدقة');
    if (n == null || n.isEmpty || habits.containsKey(n)) return;
    habits[n] = <String>[];
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('عادات يومية')),
      floatingActionButton: FloatingActionButton(onPressed: _add, child: const Icon(Icons.add)),
      body: habits.isEmpty
          ? Center(child: Text('أضف عادة بزر +', style: TextStyle(color: cs.onSurfaceVariant)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                for (final name in habits.keys.toList())
                  Builder(builder: (context) {
                    final days = _days(name);
                    var streak = 0;
                    var d = DateTime(today.year, today.month, today.day);
                    while (days.contains(dkey(d))) {
                      streak++;
                      d = d.subtract(const Duration(days: 1));
                    }
                    return panel(
                      context,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                  child: Text(name,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                              Text('${ar(streak)} 🔥', style: TextStyle(color: cs.tertiary)),
                              IconButton(
                                onPressed: () {
                                  habits.remove(name);
                                  _save();
                                },
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var i = 6; i >= 0; i--)
                                Builder(builder: (context) {
                                  final dd = today.subtract(Duration(days: i));
                                  final on = days.contains(dkey(dd));
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: () {
                                      final l = _days(name);
                                      if (on) {
                                        l.remove(dkey(dd));
                                      } else {
                                        l.add(dkey(dd));
                                      }
                                      habits[name] = l;
                                      _save();
                                    },
                                    child: Column(
                                      children: [
                                        Text(weekdaysAr[dd.weekday - 1].substring(0, 2),
                                            style: TextStyle(fontSize: 10, color: cs.onSurfaceVariant)),
                                        const SizedBox(height: 4),
                                        Container(
                                          width: 34,
                                          height: 34,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: on ? cs.primary : cs.outlineVariant.withAlpha(110),
                                          ),
                                          child: on
                                              ? Icon(Icons.check, size: 18, color: cs.onPrimary)
                                              : Text(ar(dd.day), style: const TextStyle(fontSize: 11)),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
