import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_ui.dart';
import 'home.dart' show askText;
import 'quran.dart';
import 'quran_pages.dart' show openPage;
import 'store.dart';
import 'tafsir.dart';
import 'tools_common.dart';

// ===================== 12) البحث في القرآن =====================
class QuranSearchPage extends StatefulWidget {
  final Store s;
  const QuranSearchPage(this.s, {super.key});
  @override
  State<QuranSearchPage> createState() => _QuranSearchPageState();
}

class _QuranSearchPageState extends State<QuranSearchPage> {
  static List<String>? _norm;
  final ctl = TextEditingController();
  List<(int, int)> hits = [];
  List<Surah> ss = [];
  bool busy = false, searched = false;

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    final q = norm(ctl.text);
    if (q.length < 2) return;
    setState(() => busy = true);
    await Future.delayed(const Duration(milliseconds: 30));
    final all = await QuranData.load();
    _norm ??= [
      for (final s in all)
        for (final a in s.ayahs) norm(a.text)
    ];
    final toks = q.split(' ').where((t) => t.isNotEmpty).toList();
    final out = <(int, int)>[];
    var k = 0;
    for (var si = 0; si < all.length; si++) {
      for (var ai = 0; ai < all[si].ayahs.length; ai++) {
        final t = _norm![k++];
        if (toks.every((w) => t.contains(w))) out.add((si, ai));
      }
    }
    if (mounted) {
      setState(() {
        ss = all;
        hits = out;
        busy = false;
        searched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shown = hits.length > 150 ? 150 : hits.length;
    return Scaffold(
      appBar: AppBar(title: const Text('البحث في القرآن')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: ctl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _go(),
              decoration: InputDecoration(
                hintText: 'اكتب كلمة أو أكثر من الآية',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _go),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withAlpha(180),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              ),
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          if (searched && !busy)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                    hits.isEmpty
                        ? 'لا نتائج'
                        : 'النتائج: ${ar(hits.length)}${hits.length > 150 ? ' (يُعرض أول ١٥٠)' : ''}',
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold)),
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: shown,
              itemBuilder: (_, i) {
                final (si, ai) = hits[i];
                final sr = ss[si];
                final a = sr.ayahs[ai];
                return ListTile(
                  title: Text('${sr.name} • الآية ${ar(ai + 1)}',
                      style: TextStyle(fontSize: 13, color: cs.primary, fontWeight: FontWeight.bold)),
                  subtitle: Text(a.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: quranFont, fontSize: 18, height: 1.8)),
                  onTap: () => openPage(context, widget.s, a.page),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== 13) آية اليوم =====================
class AyahOfDayPage extends StatefulWidget {
  final Store s;
  const AyahOfDayPage(this.s, {super.key});
  @override
  State<AyahOfDayPage> createState() => _AyahOfDayPageState();
}

class _AyahOfDayPageState extends State<AyahOfDayPage> {
  List<Surah>? ss;
  int si = 0, ai = 0;
  static const total = 6236;

  @override
  void initState() {
    super.initState();
    QuranData.load().then((v) {
      if (!mounted) return;
      final day = DateTime.now().difference(DateTime(2020)).inDays;
      _pick(v, (day * 2654435761) % total);
    });
  }

  void _pick(List<Surah> all, int k) {
    var rest = k % total;
    var s = 0;
    while (rest >= all[s].ayahs.length) {
      rest -= all[s].ayahs.length;
      s++;
    }
    setState(() {
      ss = all;
      si = s;
      ai = rest;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final all = ss;
    return Scaffold(
      appBar: AppBar(title: const Text('آية اليوم')),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                panel(
                  context,
                  Column(
                    children: [
                      Text('${all[si].name} • الآية ${ar(ai + 1)}',
                          style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 14),
                      Text(all[si].ayahs[ai].text,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontFamily: quranFont,
                              fontSize: 28 * widget.s.quranScale,
                              height: 2.0)),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => startAyahAudio(widget.s, all[si], ai, ai + 1),
                      icon: const Icon(Icons.headphones_outlined),
                      label: const Text('استمع'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                          context, MaterialPageRoute(builder: (_) => TafsirPage(widget.s, all[si], ai))),
                      icon: const Icon(Icons.menu_book_outlined),
                      label: const Text('تفسير'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: all[si].ayahs[ai].text));
                        snack(context, 'تم نسخ الآية');
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('نسخ'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => openPage(context, widget.s, all[si].ayahs[ai].page),
                      icon: const Icon(Icons.auto_stories_outlined),
                      label: const Text('في المصحف'),
                    ),
                    TextButton.icon(
                      onPressed: () => _pick(all, Random().nextInt(total)),
                      icon: const Icon(Icons.shuffle),
                      label: const Text('آية أخرى'),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

// ===================== 14-16) الاختبارات =====================
class _Q {
  final String prompt;
  final String? sub;
  final List<String> opts;
  final int ans;
  _Q(this.prompt, this.sub, this.opts, this.ans);
}

_Q _makeQ(int mode, List<Surah> ss, Random r) {
  for (var tries = 0; tries < 300; tries++) {
    final sr = ss[r.nextInt(ss.length)];
    final ai = r.nextInt(sr.ayahs.length);
    final words = sr.ayahs[ai].text.split(' ').where((w) => w.isNotEmpty).toList();
    if (mode == 0) {
      if (words.length < 4 || words.length > 22) continue;
      final opts = <String>[sr.name];
      while (opts.length < 4) {
        final n = ss[r.nextInt(ss.length)].name;
        if (!opts.contains(n)) opts.add(n);
      }
      opts.shuffle(r);
      return _Q('في أي سورة وردت هذه الآية؟', sr.ayahs[ai].text, opts, opts.indexOf(sr.name));
    } else if (mode == 1) {
      if (words.length < 6 || words.length > 20 || sr.ayahs.length < 6) continue;
      final cut = words.length ~/ 2;
      final correct = words.sublist(cut).join(' ');
      final opts = <String>[correct];
      var guard = 0;
      while (opts.length < 4 && guard < 100) {
        guard++;
        final o = sr.ayahs[r.nextInt(sr.ayahs.length)];
        final ow = o.text.split(' ').where((w) => w.isNotEmpty).toList();
        if (ow.length < 4) continue;
        final c2 = ow.sublist(ow.length ~/ 2).join(' ');
        if (!opts.contains(c2)) opts.add(c2);
      }
      if (opts.length < 4) continue;
      opts.shuffle(r);
      return _Q('أكمل الآية:', '${words.sublist(0, cut).join(' ')} …', opts, opts.indexOf(correct));
    } else {
      final n = sr.ayahs.length;
      final set = <int>{n};
      while (set.length < 4) {
        final v = n + r.nextInt(21) - 10;
        if (v > 0) set.add(v);
      }
      final l = set.toList()..shuffle(r);
      return _Q('كم عدد آيات ${sr.name}؟', null, l.map((e) => ar(e)).toList(), l.indexOf(n));
    }
  }
  return _Q('تعذّر توليد سؤال', null, ['حسنًا'], 0);
}

class QuizPage extends StatefulWidget {
  final Store s;
  final int mode;
  const QuizPage(this.s, this.mode, {super.key});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  List<Surah> ss = [];
  List<_Q> qs = [];
  int idx = 0, score = 0;
  int? picked;
  bool done = false;
  final rnd = Random();

  @override
  void initState() {
    super.initState();
    QuranData.load().then((v) {
      if (!mounted) return;
      ss = v;
      _round();
    });
  }

  void _round() {
    setState(() {
      qs = [for (var i = 0; i < 10; i++) _makeQ(widget.mode, ss, rnd)];
      idx = 0;
      score = 0;
      picked = null;
      done = false;
    });
  }

  void _pick(int i) {
    if (picked != null) return;
    setState(() {
      picked = i;
      if (i == qs[idx].ans) score++;
    });
    if (widget.s.haptic) {
      i == qs[idx].ans ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }
  }

  void _next() {
    if (idx + 1 < qs.length) {
      setState(() {
        idx++;
        picked = null;
      });
    } else {
      final best = widget.s.p.getInt('qbest') ?? 0;
      if (score > best) widget.s.p.setInt('qbest', score);
      setState(() => done = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const titles = ['اختبار: خمّن السورة', 'اختبار: أكمل الآية', 'اختبار: عدد الآيات'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[widget.mode])),
      body: qs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : done
              ? ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    panel(
                      context,
                      Column(
                        children: [
                          Text('نتيجتك', style: TextStyle(color: cs.onSurfaceVariant)),
                          BigText('${ar(score)} / ${ar(qs.length)}', size: 48),
                          const SizedBox(height: 6),
                          Text(score >= 9 ? 'ممتاز!' : (score >= 7 ? 'جيد جدًا' : (score >= 5 ? 'جيد' : 'حاول مرة أخرى')),
                              style: TextStyle(fontSize: 20, color: cs.primary, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 14),
                          FilledButton(onPressed: _round, child: const Text('جولة جديدة')),
                        ],
                      ),
                    ),
                  ],
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('السؤال ${ar(idx + 1)} من ${ar(qs.length)}  •  الدرجة ${ar(score)}',
                        style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    panel(
                      context,
                      Column(
                        children: [
                          Text(qs[idx].prompt,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                          if (qs[idx].sub != null) ...[
                            const SizedBox(height: 12),
                            Text(qs[idx].sub!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontFamily: quranFont, fontSize: 24, height: 2.0)),
                          ],
                        ],
                      ),
                    ),
                    for (var i = 0; i < qs[idx].opts.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: picked == null
                              ? cs.surfaceContainerHighest
                              : (i == qs[idx].ans
                                  ? Colors.green.withAlpha(90)
                                  : (i == picked ? Colors.red.withAlpha(90) : cs.surfaceContainerHighest)),
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => _pick(i),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(qs[idx].opts[i],
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: widget.mode == 1 ? 18 : 17,
                                      fontFamily: widget.mode == 1 ? quranFont : null,
                                      height: 1.8)),
                            ),
                          ),
                        ),
                      ),
                    if (picked != null)
                      FilledButton(
                          onPressed: _next, child: Text(idx + 1 < qs.length ? 'التالي' : 'النتيجة')),
                  ],
                ),
    );
  }
}

// ===================== 17) إحصائيات القرآن =====================
class QuranStatsPage extends StatelessWidget {
  const QuranStatsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('إحصائيات القرآن')),
      body: FutureBuilder<List<Surah>>(
        future: QuranData.load(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final ss = snap.data!;
          var ayat = 0, words = 0, letters = 0, meccan = 0;
          for (final s in ss) {
            if (s.meccan) meccan++;
            for (final a in s.ayahs) {
              ayat++;
              final w = a.text.split(' ').where((x) => x.isNotEmpty);
              words += w.length;
              letters += norm(a.text).replaceAll(' ', '').length;
            }
          }
          final byLen = [...ss]..sort((a, b) => b.ayahs.length.compareTo(a.ayahs.length));
          Widget row(String l, String v) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [Text(l), const Spacer(), Text(v, style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary))]),
              );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              panel(
                context,
                Column(
                  children: [
                    row('عدد السور', ar(ss.length)),
                    row('عدد الآيات', ar(ayat)),
                    row('عدد الكلمات (تقريبًا)', ar(words)),
                    row('عدد الحروف (تقريبًا)', ar(letters)),
                    row('عدد الصفحات', ar(604)),
                    row('عدد الأجزاء', ar(30)),
                    row('السور المكية', ar(meccan)),
                    row('السور المدنية', ar(ss.length - meccan)),
                  ],
                ),
              ),
              sectionTitle(context, 'أطول عشر سور'),
              panel(
                context,
                Column(children: [for (final s in byLen.take(10)) row(s.name, '${ar(s.ayahs.length)} آية')]),
              ),
              sectionTitle(context, 'أقصر عشر سور'),
              panel(
                context,
                Column(children: [for (final s in byLen.reversed.take(10)) row(s.name, '${ar(s.ayahs.length)} آية')]),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ===================== 18) العلامات المرجعية =====================
void addBookmark(Store s, int page, {String label = ''}) {
  final l = getList(s, 'bkm');
  l.add('$page|$label|${DateTime.now().millisecondsSinceEpoch}');
  s.p.setStringList('bkm', l);
}

class BookmarksPage extends StatefulWidget {
  final Store s;
  const BookmarksPage(this.s, {super.key});
  @override
  State<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends State<BookmarksPage> {
  late List<String> items;

  @override
  void initState() {
    super.initState();
    items = getList(widget.s, 'bkm');
  }

  Future<void> _add() async {
    final label = await askText(context, 'اسم العلامة (اختياري)', 'مثال: وصلت هنا');
    if (label == null) return;
    addBookmark(widget.s, widget.s.lastPage, label: label);
    setState(() => items = getList(widget.s, 'bkm'));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('العلامات المرجعية')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.bookmark_add_outlined),
        label: Text('علامة عند صفحة ${ar(widget.s.lastPage)}'),
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('لا علامات بعد. أضف علامة عند آخر صفحة قرأتها.',
                    textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final parts = items[i].split('|');
                final page = int.tryParse(parts[0]) ?? 1;
                final label = parts.length > 1 ? parts[1] : '';
                return Dismissible(
                  key: ValueKey(items[i]),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red.withAlpha(160),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    items.removeAt(i);
                    widget.s.p.setStringList('bkm', items);
                    setState(() {});
                  },
                  child: panel(
                    context,
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.bookmark, color: cs.tertiary),
                      title: Text(label.isEmpty ? 'صفحة ${ar(page)}' : label),
                      subtitle: Text('صفحة ${ar(page)} • اسحب لليسار للحذف'),
                      onTap: () => openPage(context, widget.s, page),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                );
              },
            ),
    );
  }
}

// ===================== 19) مخطط الختمة =====================
class KhatmaPage extends StatefulWidget {
  final Store s;
  const KhatmaPage(this.s, {super.key});
  @override
  State<KhatmaPage> createState() => _KhatmaPageState();
}

class _KhatmaPageState extends State<KhatmaPage> {
  int days = 30;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final per = (604 / days).ceil();
    final start = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('مخطط الختمة')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          panel(
            context,
            Column(
              children: [
                const Text('أريد أن أختم القرآن في', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final d in [7, 10, 15, 30, 60, 90, 180, 365])
                      ChoiceChip(
                        label: Text('${ar(d)} يومًا'),
                        selected: days == d,
                        onSelected: (_) => setState(() => days = d),
                      ),
                    ActionChip(
                      label: const Text('مخصص'),
                      onPressed: () async {
                        final v = await askText(context, 'عدد الأيام', 'اكتب رقمًا', number: true);
                        final n = int.tryParse(v ?? '');
                        if (n != null && n > 0 && n <= 1000) setState(() => days = n);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                BigText('${ar(per)} صفحة يوميًا', size: 28),
                Text('≈ ${ar((per / 20 * 100).round())}٪ من الجزء يوميًا',
                    style: TextStyle(color: cs.onSurfaceVariant)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    widget.s.saveWird(() => widget.s.wirdPages = per);
                    snack(context, 'تم ضبط الورد اليومي على ${ar(per)} صفحة');
                  },
                  icon: const Icon(Icons.check),
                  label: const Text('اعتمد هذا الورد'),
                ),
              ],
            ),
          ),
          sectionTitle(context, 'الجدول'),
          for (var i = 0; i < days && i < 400; i++)
            Builder(builder: (context) {
              final from = i * per + 1;
              if (from > 604) return const SizedBox.shrink();
              final to = (from + per - 1) > 604 ? 604 : from + per - 1;
              final d = start.add(Duration(days: i));
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: i == 0 ? cs.primaryContainer : cs.surfaceContainerHighest.withAlpha(160),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Text('اليوم ${ar(i + 1)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 10),
                    Text('${ar(d.day)}/${ar(d.month)}', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                    const Spacer(),
                    Text('ص ${ar(from)} - ${ar(to)}'),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => openPage(context, widget.s, from),
                      icon: const Icon(Icons.open_in_new, size: 18),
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

// ===================== 20) أسماء الله الحسنى =====================
const _names = <(String, String)>[
  ('الله', 'اسم الذات العلية المستحق للعبادة وحده'),
  ('الرحمن', 'ذو الرحمة الواسعة التي وسعت كل شيء'),
  ('الرحيم', 'الرحيم بالمؤمنين'),
  ('الملك', 'المالك لكل شيء والمتصرف فيه'),
  ('القدوس', 'المنزّه عن كل عيب ونقص'),
  ('السلام', 'السالم من كل نقص وعيب'),
  ('المؤمن', 'المصدّق لرسله والمؤمّن لعباده من الظلم'),
  ('المهيمن', 'الرقيب الحافظ لكل شيء'),
  ('العزيز', 'الغالب الذي لا يُغلب'),
  ('الجبار', 'الذي يجبر الكسير ويقهر الخلق على ما يريد'),
  ('المتكبر', 'المتعالي عن صفات الخلق'),
  ('الخالق', 'المقدّر للأشياء قبل إيجادها'),
  ('البارئ', 'الموجد للخلق بريئًا من التفاوت'),
  ('المصور', 'الذي صوّر المخلوقات كيف شاء'),
  ('الغفار', 'كثير المغفرة'),
  ('القهار', 'الغالب لكل شيء'),
  ('الوهاب', 'كثير العطاء بلا مقابل'),
  ('الرزاق', 'المتكفّل برزق جميع الخلق'),
  ('الفتاح', 'الذي يفتح أبواب الرحمة والرزق'),
  ('العليم', 'الذي أحاط علمه بكل شيء'),
  ('القابض', 'الذي يقبض الأرزاق والأرواح'),
  ('الباسط', 'الذي يبسط الرزق لمن يشاء'),
  ('الخافض', 'الذي يخفض من يشاء'),
  ('الرافع', 'الذي يرفع من يشاء'),
  ('المعز', 'الذي يعطي العزة لمن يشاء'),
  ('المذل', 'الذي يُذل من يشاء'),
  ('السميع', 'الذي يسمع كل صوت'),
  ('البصير', 'الذي يرى كل شيء'),
  ('الحكم', 'الفاصل بين الخلق بالعدل'),
  ('العدل', 'الذي لا يجور في حكمه'),
  ('اللطيف', 'الرفيق بعباده الخبير بدقائق الأمور'),
  ('الخبير', 'العالم ببواطن الأمور'),
  ('الحليم', 'الذي لا يعاجل بالعقوبة'),
  ('العظيم', 'الذي له العظمة والكبرياء'),
  ('الغفور', 'الستّار للذنوب والمتجاوز عنها'),
  ('الشكور', 'الذي يثيب على القليل بالكثير'),
  ('العلي', 'المتعالي فوق خلقه بذاته وقدره'),
  ('الكبير', 'ذو الكبرياء والعظمة'),
  ('الحفيظ', 'الحافظ لكل شيء'),
  ('المقيت', 'المتكفل بأقوات الخلق'),
  ('الحسيب', 'الكافي لعباده والمحاسب لهم'),
  ('الجليل', 'ذو الجلال والعظمة'),
  ('الكريم', 'كثير الخير والعطاء'),
  ('الرقيب', 'المراقب لكل شيء'),
  ('المجيب', 'الذي يجيب دعوة الداعين'),
  ('الواسع', 'الذي وسع علمه ورحمته كل شيء'),
  ('الحكيم', 'الذي يضع الأمور في مواضعها'),
  ('الودود', 'المحب لعباده الصالحين'),
  ('المجيد', 'ذو المجد والكرم'),
  ('الباعث', 'الذي يبعث الخلق يوم القيامة'),
  ('الشهيد', 'الحاضر الذي لا يغيب عنه شيء'),
  ('الحق', 'الثابت الذي لا شك فيه'),
  ('الوكيل', 'الكفيل بأرزاق العباد وأمورهم'),
  ('القوي', 'صاحب القوة الكاملة'),
  ('المتين', 'شديد القوة الذي لا يلحقه ضعف'),
  ('الولي', 'الناصر لعباده المؤمنين'),
  ('الحميد', 'المستحق للحمد'),
  ('المحصي', 'الذي أحصى كل شيء عددًا'),
  ('المبدئ', 'الذي بدأ الخلق'),
  ('المعيد', 'الذي يعيد الخلق بعد الموت'),
  ('المحيي', 'الذي يحيي الخلق'),
  ('المميت', 'الذي يميت من يشاء'),
  ('الحي', 'ذو الحياة الكاملة الأبدية'),
  ('القيوم', 'القائم بنفسه المقيم لغيره'),
  ('الواجد', 'الذي لا يعجزه شيء'),
  ('الماجد', 'ذو المجد والعظمة'),
  ('الواحد', 'المتفرد في ذاته وصفاته'),
  ('الصمد', 'الذي تصمد إليه الخلائق في حوائجها'),
  ('القادر', 'الذي له القدرة على كل شيء'),
  ('المقتدر', 'بالغ القدرة'),
  ('المقدم', 'الذي يقدّم من يشاء'),
  ('المؤخر', 'الذي يؤخر من يشاء'),
  ('الأول', 'الذي ليس قبله شيء'),
  ('الآخر', 'الذي ليس بعده شيء'),
  ('الظاهر', 'الذي ليس فوقه شيء'),
  ('الباطن', 'الذي ليس دونه شيء'),
  ('الوالي', 'المتصرف في الخلق'),
  ('المتعالي', 'المتنزه عن نقائص الخلق'),
  ('البر', 'المحسن إلى عباده'),
  ('التواب', 'الذي يقبل توبة التائبين'),
  ('المنتقم', 'الذي ينتقم ممن عصاه'),
  ('العفو', 'الذي يمحو الذنوب ويتجاوز عنها'),
  ('الرؤوف', 'شديد الرحمة'),
  ('مالك الملك', 'المتصرف في ملكه كيف يشاء'),
  ('ذو الجلال والإكرام', 'صاحب العظمة والفضل'),
  ('المقسط', 'العادل في حكمه'),
  ('الجامع', 'الذي يجمع الخلق ليوم الحساب'),
  ('الغني', 'المستغني عن خلقه'),
  ('المغني', 'الذي يغني من يشاء'),
  ('المانع', 'الذي يمنع من يشاء'),
  ('الضار', 'الذي يقدّر الضر لحكمة'),
  ('النافع', 'الذي يقدّر النفع لمن يشاء'),
  ('النور', 'منوّر السماوات والأرض'),
  ('الهادي', 'الذي يهدي عباده إلى الحق'),
  ('البديع', 'مبدع الخلق على غير مثال'),
  ('الباقي', 'الذي لا يفنى'),
  ('الوارث', 'الباقي بعد فناء الخلق'),
  ('الرشيد', 'الذي يرشد الخلق إلى ما ينفعهم'),
  ('الصبور', 'الذي لا يعاجل العصاة بالعقوبة'),
];

class NamesPage extends StatefulWidget {
  const NamesPage({super.key});
  @override
  State<NamesPage> createState() => _NamesPageState();
}

class _NamesPageState extends State<NamesPage> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nq = norm(q);
    final list = <(int, String, String)>[
      for (var i = 0; i < _names.length; i++)
        if (nq.isEmpty || norm(_names[i].$1).contains(nq) || norm(_names[i].$2).contains(nq))
          (i + 1, _names[i].$1, _names[i].$2)
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('أسماء الله الحسنى')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => q = v),
              decoration: InputDecoration(
                hintText: 'ابحث في الأسماء ومعانيها',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: cs.surfaceContainerHighest.withAlpha(180),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final e = list[i];
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: cs.primaryContainer, borderRadius: BorderRadius.circular(12)),
                    child: Text(ar(e.$1),
                        style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                  ),
                  title: Text(e.$2,
                      style: const TextStyle(fontFamily: quranFont, fontSize: 22, fontWeight: FontWeight.bold)),
                  subtitle: Text(e.$3),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: e.$2));
                    snack(context, 'تم نسخ الاسم');
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
