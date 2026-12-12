import 'dart:async';
import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_ui.dart';
import 'gen_flags.dart';
import 'home.dart' show askText;
import 'quran.dart';
import 'reciters.dart';
import 'store.dart';
import 'tafsir.dart';
import 'tasmee.dart';
import 'tools_quran.dart' show addBookmark;

class MushafPager extends StatefulWidget {
  final Store s;
  final int page;
  const MushafPager(this.s, this.page, {super.key});
  @override
  State<MushafPager> createState() => _MushafPagerState();
}

class _MushafPagerState extends State<MushafPager> {
  late final PageController pc;
  late int cur;
  Timer? timer;
  List<Surah>? surahs;
  List<List<(int, int)>>? pages;
  int _lastAudio = -1;
  bool chrome = true;

  @override
  void initState() {
    super.initState();
    cur = widget.page.clamp(1, 604);
    pc = PageController(initialPage: cur - 1);
    _load();
    widget.s.set(() => widget.s.lastPage = cur);
    _arm();
    aplayer.addListener(_onAudio);
  }

  Future<void> _load() async {
    final a = await QuranData.load();
    final b = await QuranData.pages();
    if (mounted) {
      setState(() {
        surahs = a;
        pages = b;
      });
    }
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    aplayer.removeListener(_onAudio);
    timer?.cancel();
    pc.dispose();
    super.dispose();
  }

  void _onAudio() {
    if (!mounted) return;
    final ss = surahs;
    if (aplayer.active && ss != null && aplayer.surah >= 1 && aplayer.surah <= ss.length) {
      final id = aplayer.surah * 1000 + aplayer.ayah;
      if (id != _lastAudio) {
        _lastAudio = id;
        final pgn = ss[aplayer.surah - 1].ayahs[aplayer.ayah].page;
        if (pgn != cur && pc.hasClients) {
          pc.animateToPage(pgn - 1,
              duration: const Duration(milliseconds: 350), curve: Curves.easeInOut);
        }
      }
    }
    setState(() {});
  }

  void _toggleChrome() {
    setState(() => chrome = !chrome);
    SystemChrome.setEnabledSystemUIMode(chrome ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  void _arm() {
    timer?.cancel();
    final p = cur;
    timer = Timer(const Duration(seconds: 6), () => widget.s.markPage(p));
  }

  void _changed(int i) {
    setState(() => cur = i + 1);
    widget.s.set(() => widget.s.lastPage = cur);
    _arm();
  }

  Future<void> _jump() async {
    final v = await askText(context, 'اذهب إلى صفحة', 'من ١ إلى ٦٠٤', number: true);
    final n = int.tryParse(v ?? '');
    if (n != null && n >= 1 && n <= 604) pc.jumpToPage(n - 1);
  }

  void _tafsir(Surah sr, int ai) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => TafsirPage(widget.s, sr, ai)));

  void _tasmee(Surah sr, int ai) {
    qplayer.stop();
    aplayer.stop();
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => TasmeePage(widget.s, sr, ai, opt: 4)));
  }

  void _ayahSheet(int si, int ai) {
    final sr = surahs![si];
    final a = sr.ayahs[ai];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text('${sr.name} • الآية ${ar(ai + 1)}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.play_circle_outline),
              title: const Text('استماع من هذه الآية'),
              onTap: () {
                Navigator.pop(ctx);
                startAyahAudio(widget.s, sr, ai, sr.ayahs.length);
              },
            ),
            ListTile(
              leading: const Icon(Icons.repeat_one),
              title: const Text('استماع لهذه الآية فقط'),
              onTap: () {
                Navigator.pop(ctx);
                startAyahAudio(widget.s, sr, ai, ai + 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined),
              title: const Text('تفسير ابن كثير'),
              onTap: () {
                Navigator.pop(ctx);
                _tafsir(sr, ai);
              },
            ),
            ListTile(
              leading: const Icon(Icons.mic_none),
              title: const Text('تسميع من هذه الآية'),
              onTap: () {
                Navigator.pop(ctx);
                _tasmee(sr, ai);
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('نسخ الآية'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: a.text));
                Navigator.pop(ctx);
                snack(context, 'تم نسخ الآية');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.s;
    final ss = surahs;
    final pg = pages;
    final entries = pg == null ? <(int, int)>[] : pg[cur];
    final first = entries.isEmpty ? null : entries.first;
    final sr = (ss != null && first != null) ? ss[first.$1] : null;
    final juz = (sr != null && first != null) ? sr.ayahs[first.$2].juz : 0;
    final hl = aplayer.active ? (aplayer.surah - 1, aplayer.ayah) : null;
    final bg = Color.alphaBlend(Colors.black.withAlpha(110), cs.primary);
    final Widget body = (ss == null || pg == null)
        ? const Center(child: CircularProgressIndicator())
        : PageView.builder(
            controller: pc,
            itemCount: 604,
            onPageChanged: _changed,
            itemBuilder: (_, i) => MushafPageView(ss, pg[i + 1], i + 1,
                hl: hl, onTap: _ayahSheet, tone: s.mushafPaper, frame: s.showFrame),
          );
    return Scaffold(
      backgroundColor: bg,
      appBar: chrome
          ? AppBar(
              title: Text(sr == null ? 'المصحف' : '${sr.name} • الجزء ${ar(juz)}',
                  style: const TextStyle(fontSize: 16)),
              actions: [
                IconButton(
                  tooltip: 'استماع للصفحة',
                  icon: const Icon(Icons.headphones_outlined),
                  onPressed: sr == null
                      ? null
                      : () => startAyahAudio(widget.s, sr, first!.$2, sr.ayahs.length),
                ),
                IconButton(
                  tooltip: 'تسميع الصفحة',
                  icon: const Icon(Icons.mic_none),
                  onPressed: sr == null ? null : () => _tasmee(sr, first!.$2),
                ),
                PopupMenuButton<int>(
                  onSelected: (v) {
                    if (v == 0) {
                      _jump();
                    } else if (v == 1) {
                      Navigator.push(
                          context, MaterialPageRoute(builder: (_) => ReciterPage(widget.s)));
                    } else if (v == 2) {
                      if (sr != null) _tafsir(sr, first!.$2);
                    } else if (v == 3) {
                      _toggleChrome();
                    } else {
                      addBookmark(widget.s, cur);
                      snack(context, 'تمت إضافة علامة مرجعية');
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 0, child: Text('اذهب إلى صفحة')),
                    PopupMenuItem(value: 1, child: Text('القرّاء')),
                    PopupMenuItem(value: 2, child: Text('تفسير ابن كثير')),
                    PopupMenuItem(value: 3, child: Text('ملء الشاشة')),
                    PopupMenuItem(value: 4, child: Text('إضافة علامة هنا')),
                  ],
                ),
              ],
            )
          : null,
      body: Stack(
        children: [
          Positioned.fill(child: body),
          if (!chrome)
            Positioned(
              top: 6,
              left: 6,
              child: SafeArea(
                child: IconButton.filledTonal(
                  tooltip: 'إنهاء ملء الشاشة',
                  onPressed: _toggleChrome,
                  icon: const Icon(Icons.fullscreen_exit),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: (chrome && sr != null) ? BottomPlayer(widget.s, sr) : null,
    );
  }
}

class _Blk {
  final int kind; // 0 اسم السورة، 1 البسملة، 2 آيات
  final String text;
  final int si;
  final List<(String, int)> ayat;
  _Blk(this.kind, this.text, {this.si = -1, List<(String, int)>? a}) : ayat = a ?? [];
}

const _bsm = 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ';

List<_Blk> _blocks(List<Surah> ss, List<(int, int)> entries) {
  final out = <_Blk>[];
  for (final (si, ai) in entries) {
    final sr = ss[si];
    if (ai == 0) {
      out.add(_Blk(0, sr.name, si: si));
      if (sr.n != 1 && sr.n != 9) out.add(_Blk(1, _bsm, si: si));
    }
    final item = (sr.ayahs[ai].text, ai + 1);
    if (out.isNotEmpty && out.last.kind == 2) {
      out.last.ayat.add(item);
    } else {
      out.add(_Blk(2, '', si: si, a: [item]));
    }
  }
  return out;
}

InlineSpan _span(_Blk b, double fs, Color text, Color accent,
    {(int, int)? hl, Color? hlColor, TapGestureRecognizer Function(int, int)? rec}) {
  return TextSpan(
    style: TextStyle(fontFamily: quranFont, fontSize: fs, height: 1.9, color: text),
    children: [
      for (final (t, n) in b.ayat) ...[
        TextSpan(
          text: '$t ',
          recognizer: rec?.call(b.si, n - 1),
          style: (hl != null && hl.$1 == b.si && hl.$2 == n - 1)
              ? TextStyle(backgroundColor: hlColor)
              : null,
        ),
        TextSpan(
          text: hasQuranFont ? '\u06DD${ar(n)} ' : '﴿${ar(n)}﴾ ',
          recognizer: rec?.call(b.si, n - 1),
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.bold,
            backgroundColor: (hl != null && hl.$1 == b.si && hl.$2 == n - 1) ? hlColor : null,
          ),
        ),
      ],
    ],
  );
}

TextStyle _plain(double fs, {bool bold = false, Color? c}) => TextStyle(
    fontFamily: quranFont,
    fontSize: fs,
    height: 1.7,
    fontWeight: bold ? FontWeight.bold : null,
    color: c);

double _measure(List<_Blk> bl, double fs, double w) {
  var h = 0.0;
  for (final b in bl) {
    final tp = TextPainter(
      textDirection: TextDirection.rtl,
      textAlign: b.kind == 2 ? TextAlign.justify : TextAlign.center,
      text: b.kind == 2
          ? _span(b, fs, Colors.black, Colors.black)
          : TextSpan(text: b.text, style: _plain(b.kind == 0 ? fs * 1.1 : fs)),
    )..layout(maxWidth: b.kind == 0 ? w - 44 : w);
    h += tp.height + (b.kind == 0 ? 26 : b.kind == 1 ? 4 : 0);
    tp.dispose();
  }
  return h;
}

final Map<String, double> _fitCache = {};

double _fit(List<_Blk> bl, int page, double w, double h) {
  final key = '$page-${w.round()}-${h.round()}';
  final c = _fitCache[key];
  if (c != null) return c;
  var lo = 10.0, hi = 40.0;
  for (var k = 0; k < 9; k++) {
    final mid = (lo + hi) / 2;
    if (_measure(bl, mid, w) <= h) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  _fitCache[key] = lo;
  return lo;
}

class _FramePainter extends CustomPainter {
  final Color gold, ink, paper;
  _FramePainter(this.gold, this.ink, this.paper);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(3, 3, w - 6, h - 6), const Radius.circular(14)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(10, 10, w - 20, h - 20), const Radius.circular(9)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ink.withAlpha(150),
    );
    for (final c in [Offset(10, 10), Offset(w - 10, 10), Offset(10, h - 10), Offset(w - 10, h - 10)]) {
      final d = Path()
        ..moveTo(c.dx, c.dy - 8)
        ..lineTo(c.dx + 8, c.dy)
        ..lineTo(c.dx, c.dy + 8)
        ..lineTo(c.dx - 8, c.dy)
        ..close();
      canvas.drawPath(d, Paint()..color = paper);
      canvas.drawPath(
        d,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = gold,
      );
      canvas.drawCircle(c, 2.4, Paint()..color = gold);
    }
  }

  @override
  bool shouldRepaint(_FramePainter o) => o.gold != gold || o.ink != ink || o.paper != paper;
}

class _StarPainter extends CustomPainter {
  final Color gold, paper;
  _StarPainter(this.gold, this.paper);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 1;
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final rr = i.isEven ? r : r * 0.78;
      final a = -pi / 2 + i * pi / 8;
      final x = c.dx + rr * cos(a), y = c.dy + rr * sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = paper);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = gold,
    );
    canvas.drawCircle(
      c,
      r * 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = gold.withAlpha(160),
    );
  }

  @override
  bool shouldRepaint(_StarPainter o) => o.gold != gold || o.paper != paper;
}

class _BannerPainter extends CustomPainter {
  final Color gold;
  _BannerPainter(this.gold);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Path()
      ..moveTo(0, h / 2)
      ..lineTo(h * 0.45, 0)
      ..lineTo(w - h * 0.45, 0)
      ..lineTo(w, h / 2)
      ..lineTo(w - h * 0.45, h)
      ..lineTo(h * 0.45, h)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(colors: [
          gold.withAlpha(90),
          gold.withAlpha(35),
          gold.withAlpha(90),
        ]).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = gold,
    );
    canvas.save();
    canvas.translate(3, 3);
    canvas.scale((w - 6) / w, (h - 6) / h);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = gold.withAlpha(170),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BannerPainter o) => o.gold != gold;
}

class MushafPageView extends StatefulWidget {
  final List<Surah> ss;
  final List<(int, int)> entries;
  final int page;
  final (int, int)? hl;
  final void Function(int si, int ai) onTap;
  final int tone;
  final bool frame;
  const MushafPageView(this.ss, this.entries, this.page,
      {this.hl, required this.onTap, this.tone = 0, this.frame = true, super.key});
  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  final Map<int, TapGestureRecognizer> _rec = {};

  TapGestureRecognizer _r(int si, int ai) => _rec.putIfAbsent(
      si * 1000 + ai, () => TapGestureRecognizer()..onTap = () => widget.onTap(si, ai));

  @override
  void dispose() {
    for (final r in _rec.values) {
      r.dispose();
    }
    super.dispose();
  }

  Widget _banner(String name, double fs, ColorScheme cs, Color ink) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: CustomPaint(
        painter: _BannerPainter(cs.tertiary),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
          child: Center(
            child: Text(name,
                textAlign: TextAlign.center,
                style: _plain(fs * 1.1, bold: true, c: ink)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final Color paper, ink;
    if (dark || widget.tone == 2) {
      paper = dark ? cs.surfaceContainer : const Color(0xFF22302E);
      ink = const Color(0xFFEDE3D0);
    } else if (widget.tone == 1) {
      paper = const Color(0xFFFFFFFF);
      ink = const Color(0xFF1B1B1B);
    } else {
      paper = const Color(0xFFFBF1DC);
      ink = const Color(0xFF2A2118);
    }
    final bl = _blocks(widget.ss, widget.entries);
    final first = widget.entries.isEmpty ? null : widget.entries.first;
    final sr = first == null ? null : widget.ss[first.$1];
    final juz = (sr == null || first == null) ? 0 : sr.ayahs[first.$2].juz;
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withAlpha(70), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: CustomPaint(
        painter: widget.frame ? _FramePainter(cs.tertiary, cs.primary, paper) : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 10),
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              final h = c.maxHeight - 24 - 40;
              final fs = bl.isEmpty ? 20.0 : _fit(bl, widget.page, w, h);
              return Column(
                children: [
                  SizedBox(
                    height: 24,
                    child: Row(
                      children: [
                        Text(sr?.name ?? '',
                            style: TextStyle(
                                fontSize: 12, color: cs.tertiary, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        Text('الجزء ${ar(juz)}',
                            style: TextStyle(
                                fontSize: 12, color: cs.tertiary, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: h,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: w,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final b in bl)
                                if (b.kind == 0)
                                  _banner(b.text, fs, cs, ink)
                                else if (b.kind == 1)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(b.text,
                                        textAlign: TextAlign.center,
                                        style: _plain(fs, c: ink)),
                                  )
                                else
                                  Text.rich(
                                    _span(b, fs, ink, cs.tertiary,
                                        hl: widget.hl,
                                        hlColor: cs.primary.withAlpha(50),
                                        rec: _r),
                                    textAlign: TextAlign.justify,
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 40,
                    child: Row(
                      children: [
                        Expanded(child: Container(height: 1, color: cs.tertiary.withAlpha(130))),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 36,
                          height: 36,
                          child: CustomPaint(
                            painter: _StarPainter(cs.tertiary, paper),
                            child: Center(
                              child: Text(ar(widget.page),
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: ink)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Container(height: 1, color: cs.tertiary.withAlpha(130))),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
