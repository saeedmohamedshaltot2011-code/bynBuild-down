import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_ui.dart';
import 'gen_flags.dart';
import 'home.dart' show askText;
import 'memory_page.dart';
import 'mushaf_page.dart';
import 'quran.dart';
import 'reciters.dart';
import 'settings.dart';
import 'store.dart';
import 'tafsir.dart';
import 'tasmee.dart';

void openPage(BuildContext context, Store s, int page) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => MushafPager(s, page)));
}

void openSurah(BuildContext context, Store s, Surah sr) {
  s.set(() => s.lastSurah = sr.n);
  if (s.readMode == 1) {
    openPage(context, s, sr.ayahs.first.page);
  } else {
    Navigator.push(context, MaterialPageRoute(builder: (_) => QuranReader(s, sr)));
  }
}

class QuranPage extends StatefulWidget {
  final Store s;
  const QuranPage(this.s, {super.key});
  @override
  State<QuranPage> createState() => _QuranPageState();
}

class _QuranPageState extends State<QuranPage> {
  final Future<List<Surah>> f = QuranData.load();
  String q = '';

  Future<void> _jump() async {
    final v = await askText(context, 'اذهب إلى صفحة', 'من ١ إلى ٦٠٤', number: true);
    final n = int.tryParse(v ?? '');
    if (n != null && n >= 1 && n <= 604 && mounted) openPage(context, widget.s, n);
  }

  Widget _wird(BuildContext context, ColorScheme cs) {
    final s = widget.s;
    if (!s.wirdOn) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: cs.secondaryContainer.withAlpha(170), borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Icon(Icons.auto_awesome, color: cs.primary),
            const SizedBox(width: 10),
            const Expanded(child: Text('اضبط وردًا يوميًا واحصل على تذكير إن لم تقرأه')),
            TextButton(
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(s))),
              child: const Text('تفعيل'),
            ),
          ],
        ),
      );
    }
    final done = s.wirdDone;
    final cnt = s.wirdCount;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [cs.primary, Color.alphaBlend(cs.tertiary.withAlpha(110), cs.primary)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(done ? Icons.check_circle : Icons.menu_book, color: cs.onPrimary),
              const SizedBox(width: 8),
              Text('ورد اليوم',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: cs.onPrimary)),
            ],
          ),
          const SizedBox(height: 6),
          Text(done ? 'أتممت وردك اليوم، تقبّل الله منك' : 'قرأت ${ar(cnt)} من ${ar(s.wirdPages)} صفحة',
              style: TextStyle(color: cs.onPrimary.withAlpha(230))),
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: s.wirdPages == 0 ? 0 : cnt / s.wirdPages,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: Colors.white.withAlpha(50),
            color: Colors.white,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: cs.onPrimary, foregroundColor: cs.primary),
                onPressed: () => openPage(context, s, s.lastPage),
                icon: const Icon(Icons.play_arrow),
                label: const Text('تابع الورد'),
              ),
              const SizedBox(width: 8),
              if (!done)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: cs.onPrimary, side: BorderSide(color: cs.onPrimary)),
                  onPressed: s.markWirdDone,
                  child: const Text('تم'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('المصحف الشريف'),
          centerTitle: true,
          actions: [
            IconButton(
                tooltip: 'سجل الحفظ',
                icon: const Icon(Icons.insights_outlined),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => MemoryPage(widget.s)))),
            IconButton(
                tooltip: 'اذهب إلى صفحة',
                icon: const Icon(Icons.find_in_page_outlined),
                onPressed: _jump),
          ],
          bottom: TabBar(
            labelColor: barFg(context),
            unselectedLabelColor: barFg(context).withAlpha(170),
            indicatorColor: Theme.of(context).colorScheme.tertiary,
            tabs: const [Tab(text: 'السور'), Tab(text: 'الأجزاء')],
          ),
        ),
        body: FutureBuilder<List<Surah>>(
          future: f,
          builder: (context, snap) {
            if (snap.hasError) return const Center(child: Text('تعذّر تحميل المصحف'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final all = snap.data!;
            return ListenableBuilder(
              listenable: widget.s,
              builder: (context, _) {
                final nq = norm(q);
                final list = all
                    .where((x) =>
                        q.trim().isEmpty || norm(x.name).contains(nq) || '${x.n}' == q.trim())
                    .toList();
                final s = widget.s;
                final hasLast = s.readMode == 1 ? s.lastPage > 1 : s.lastSurah > 0;
                final starts = <int, int>{};
                for (final sr in all) {
                  for (final a in sr.ayahs) {
                    final p = starts[a.juz];
                    if (p == null || a.page < p) starts[a.juz] = a.page;
                  }
                }
                return TabBarView(
                  children: [
                    ListView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      children: [
                        _wird(context, cs),
                        if (hasLast && q.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(18),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => s.readMode == 1
                                    ? openPage(context, s, s.lastPage)
                                    : openSurah(context, s, all[s.lastSurah - 1]),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    children: [
                                      Icon(Icons.bookmark, color: cs.primary),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          s.readMode == 1
                                              ? 'متابعة القراءة: صفحة ${ar(s.lastPage)}'
                                              : 'متابعة القراءة: ${all[s.lastSurah - 1].name}',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: cs.onPrimaryContainer),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_left),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        TextField(
                          onChanged: (v) => setState(() => q = v),
                          decoration: InputDecoration(
                            hintText: 'ابحث باسم السورة أو رقمها',
                            prefixIcon: const Icon(Icons.search),
                            filled: true,
                            fillColor: cs.surfaceContainerHighest.withAlpha(160),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final sr in list)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: cs.primaryContainer,
                                  borderRadius: BorderRadius.circular(14)),
                              child: Text(ar(sr.n),
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                            ),
                            title: Text(sr.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                            subtitle: Text(
                                '${sr.meccan ? 'مكية' : 'مدنية'} • ${ar(sr.ayahs.length)} آية • صفحة ${ar(sr.ayahs.first.page)}'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => openSurah(context, s, sr),
                          ),
                      ],
                    ),
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        for (var j = 1; j <= 30; j++)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 42,
                              height: 42,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: cs.secondaryContainer,
                                  borderRadius: BorderRadius.circular(14)),
                              child: Text(ar(j),
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: cs.onSecondaryContainer)),
                            ),
                            title: Text('الجزء ${ar(j)}',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                            subtitle: Text('يبدأ من صفحة ${ar(starts[j] ?? 1)}'),
                            trailing: const Icon(Icons.chevron_left),
                            onTap: () => openPage(context, s, starts[j] ?? 1),
                          ),
                      ],
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class QuranReader extends StatefulWidget {
  final Store s;
  final Surah surah;
  const QuranReader(this.s, this.surah, {super.key});
  @override
  State<QuranReader> createState() => _QuranReaderState();
}

class _QuranReaderState extends State<QuranReader> {
  int? sel;
  late final List<GlobalKey> keys;
  int _last = -1;

  @override
  void initState() {
    super.initState();
    keys = List.generate(widget.surah.ayahs.length, (_) => GlobalKey());
    aplayer.addListener(_onAudio);
  }

  @override
  void dispose() {
    aplayer.removeListener(_onAudio);
    super.dispose();
  }

  void _onAudio() {
    if (!mounted) return;
    if (aplayer.active && aplayer.surah == widget.surah.n && aplayer.ayah != _last) {
      _last = aplayer.ayah;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = keys[aplayer.ayah].currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx,
              duration: const Duration(milliseconds: 350), alignment: 0.2);
        }
      });
    }
    setState(() {});
  }

  void _tasmee() {
    qplayer.stop();
    aplayer.stop();
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => TasmeePage(widget.s, widget.surah, sel ?? 0)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sr = widget.surah;
    final s = widget.s;
    final bsm = sr.n != 1 && sr.n != 9;
    final playing = aplayer.active && aplayer.surah == sr.n ? aplayer.ayah : -1;
    return Scaffold(
      appBar: AppBar(
        title: Text(sr.name),
        centerTitle: true,
        actions: [
          IconButton(
              tooltip: 'القرّاء',
              icon: const Icon(Icons.record_voice_over_outlined),
              onPressed: () =>
                  Navigator.push(context, MaterialPageRoute(builder: (_) => ReciterPage(s)))),
          IconButton(tooltip: 'تسميع', icon: const Icon(Icons.mic_none), onPressed: _tasmee),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [cs.primary, Color.alphaBlend(cs.tertiary.withAlpha(110), cs.primary)],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cs.tertiary, width: 1.5),
              ),
              child: Column(
                children: [
                  Text(sr.name,
                      style: TextStyle(
                          fontFamily: quranFont,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: cs.onPrimary)),
                  const SizedBox(height: 4),
                  Text('${sr.meccan ? 'مكية' : 'مدنية'} • ${ar(sr.ayahs.length)} آية',
                      style: TextStyle(fontSize: 13, color: cs.onPrimary.withAlpha(220))),
                  if (bsm) ...[
                    const SizedBox(height: 12),
                    Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                        style: TextStyle(fontFamily: quranFont, fontSize: 26, color: cs.onPrimary)),
                  ],
                ],
              ),
            ),
            for (var idx = 0; idx < sr.ayahs.length; idx++)
              Container(
                key: keys[idx],
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: playing == idx
                      ? cs.tertiary.withAlpha(55)
                      : (sel == idx ? cs.primaryContainer.withAlpha(150) : Colors.transparent),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => sel = sel == idx ? null : idx),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Text.rich(
                          TextSpan(children: [
                            TextSpan(text: sr.ayahs[idx].text),
                            TextSpan(
                              text: hasQuranFont ? ' \u06DD${ar(idx + 1)}' : ' ﴿${ar(idx + 1)}﴾',
                              style: TextStyle(
                                  color: cs.tertiary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 22 * s.quranScale),
                            ),
                          ]),
                          textAlign: TextAlign.justify,
                          style: TextStyle(
                              fontFamily: quranFont,
                              fontSize: 26 * s.quranScale,
                              height: 2.0,
                              color: cs.onSurface),
                        ),
                        if (sel == idx)
                          Wrap(
                            alignment: WrapAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: () => startAyahAudio(s, sr, idx, sr.ayahs.length),
                                icon: const Icon(Icons.play_circle_outline),
                                label: const Text('استماع من هنا'),
                              ),
                              TextButton.icon(
                                onPressed: () => startAyahAudio(s, sr, idx, idx + 1),
                                icon: const Icon(Icons.repeat_one),
                                label: const Text('هذه الآية فقط'),
                              ),
                              TextButton.icon(
                                onPressed: _tasmee,
                                icon: const Icon(Icons.mic_none),
                                label: const Text('تسميع من هنا'),
                              ),
                              TextButton.icon(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => TafsirPage(s, sr, idx))),
                                icon: const Icon(Icons.menu_book_outlined),
                                label: const Text('تفسير'),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  Clipboard.setData(ClipboardData(text: sr.ayahs[idx].text));
                                  snack(context, 'تم نسخ الآية');
                                },
                                icon: const Icon(Icons.copy),
                                label: const Text('نسخ'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomPlayer(s, sr),
    );
  }
}
