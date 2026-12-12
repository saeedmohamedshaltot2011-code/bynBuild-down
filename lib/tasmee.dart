import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_ui.dart';
import 'home.dart' show askText;
import 'memory_page.dart';
import 'quran.dart';
import 'reciters.dart';
import 'store.dart';
import 'voice_tasmee.dart' show VoiceTasmeePage;

const _gradeNames = ['إعادة', 'جيد', 'جيد جدًا', 'ممتاز'];
const _optLabels = ['آية', '٣ آيات', '٥ آيات', '١٠ آيات', 'الصفحة', 'للنهاية'];
const _optCounts = [1, 3, 5, 10, 0, 0];

Color gradeColor(int g) {
  switch (g) {
    case 3:
      return Colors.green.shade600;
    case 2:
      return Colors.blue.shade600;
    case 1:
      return Colors.orange.shade700;
    default:
      return Colors.red.shade600;
  }
}

/// نظام التسميع: يعتمد على تقييمك الذاتي أو على عدد التلميحات، وليس على التعرّف على الصوت
class TasmeePage extends StatefulWidget {
  final Store s;
  final Surah surah;
  final int start;
  final int opt;
  final List<int>? queue;
  const TasmeePage(this.s, this.surah, this.start, {this.opt = 1, this.queue, super.key});
  @override
  State<TasmeePage> createState() => _TasmeePageState();
}

class _TasmeePageState extends State<TasmeePage> {
  late int from, to, opt, mode;
  List<int> queue = [];
  int pos = 0, hints = 0;
  bool revealed = false, rated = false;
  int? autoG;
  final Map<int, int> res = {};

  Surah get sr => widget.surah;
  Store get st => widget.s;
  int get cur => queue[pos];
  Ayah get ayah => sr.ayahs[cur];
  List<String> get words => ayah.text.split(' ').where((w) => w.isNotEmpty).toList();

  @override
  void initState() {
    super.initState();
    opt = widget.opt.clamp(0, 5);
    mode = st.tMode;
    from = widget.start.clamp(0, sr.ayahs.length - 1);
    to = from;
    final q = widget.queue;
    if (q != null && q.isNotEmpty) {
      queue = List.of(q);
      from = q.first;
      to = q.last;
    } else {
      _build();
    }
  }

  @override
  void dispose() {
    aplayer.stop();
    super.dispose();
  }

  void _reset() {
    pos = 0;
    hints = 0;
    revealed = false;
    rated = false;
    autoG = null;
  }

  void _build() {
    final ays = sr.ayahs;
    from = from.clamp(0, ays.length - 1);
    int t;
    if (opt == 4) {
      t = from;
      while (t + 1 < ays.length && ays[t + 1].page == ays[from].page) {
        t++;
      }
    } else if (opt == 5) {
      t = ays.length - 1;
    } else {
      t = min(from + _optCounts[opt] - 1, ays.length - 1);
    }
    to = t;
    queue = [for (var a = from; a <= to; a++) a];
    res.clear();
    _reset();
  }

  void _listen() => startAyahAudio(st, sr, cur, cur + 1);

  void _reveal() => setState(() => revealed = true);

  int _autoGrade() {
    final n = words.length;
    if (hints == 0) return 3;
    final r = hints / n;
    if (r <= 0.15) return 2;
    if (r <= 0.4) return 1;
    return 0;
  }

  void _record(int g) {
    autoG = g;
    rated = true;
    res[cur] = g;
    st.recordMem(sr.n, cur, g);
    if (st.soundOn && g >= 2) st.sfx.complete(st.volume);
    if (st.haptic) {
      g == 3 ? HapticFeedback.heavyImpact() : HapticFeedback.lightImpact();
    }
  }

  void _hint() {
    final n = words.length;
    if (hints >= n) return;
    setState(() {
      hints++;
      if (hints >= n) {
        revealed = true;
        _record(0);
      }
    });
    if (st.haptic) HapticFeedback.selectionClick();
  }

  void _doneHint() {
    setState(() {
      revealed = true;
      _record(_autoGrade());
    });
  }

  void _rate(int g) {
    setState(() => _record(g));
    if (st.tAuto) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) _next();
      });
    }
  }

  void _next() {
    aplayer.stop();
    if (pos + 1 < queue.length) {
      setState(() {
        pos++;
        hints = 0;
        revealed = false;
        rated = false;
        autoG = null;
      });
    } else {
      _summary();
    }
  }

  void _summary() {
    if (res.isEmpty || !mounted) return;
    final cnt = [0, 0, 0, 0];
    for (final g in res.values) {
      cnt[g]++;
    }
    final avg = res.values.reduce((a, b) => a + b) / res.length;
    final pct = (avg / 3 * 100).round();
    final overall = avg >= 2.6 ? 3 : (avg >= 1.8 ? 2 : (avg >= 0.9 ? 1 : 0));
    final weak = [
      for (final e in res.entries)
        if (e.value == 0) e.key
    ]..sort();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 10),
                decoration: BoxDecoration(
                    color: gradeColor(overall), borderRadius: BorderRadius.circular(30)),
                child: Text(_gradeNames[overall],
                    style: const TextStyle(
                        color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              Text('الإتقان ${ar(pct)}٪ • ${ar(res.length)} آية'),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var g = 3; g >= 0; g--)
                    Chip(
                      backgroundColor: gradeColor(g).withAlpha(40),
                      side: BorderSide(color: gradeColor(g)),
                      label: Text('${_gradeNames[g]}: ${ar(cnt[g])}'),
                    ),
                ],
              ),
              if (weak.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('آيات تحتاج إعادة: ${weak.map((a) => ar(a + 1)).join('، ')}',
                    textAlign: TextAlign.center),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  if (weak.isNotEmpty)
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          setState(() {
                            queue = List.of(weak);
                            res.clear();
                            _reset();
                          });
                        },
                        child: const Text('راجع الضعيفة'),
                      ),
                    ),
                  if (weak.isNotEmpty) const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        setState(_build);
                      },
                      child: const Text('إعادة الكل'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(String w, ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      height: 12,
      width: (norm(w).length * 7 + 10).toDouble(),
      decoration: BoxDecoration(
          color: cs.outlineVariant.withAlpha(200), borderRadius: BorderRadius.circular(6)),
    );
  }

  Widget _controls(ColorScheme cs) {
    final last = pos + 1 >= queue.length;
    final listenBtn = IconButton.filledTonal(
        tooltip: 'استمع للآية',
        onPressed: _listen,
        icon: const Icon(Icons.headphones_outlined));
    if (!revealed) {
      return Row(
        children: [
          listenBtn,
          const SizedBox(width: 10),
          if (mode == 1) ...[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _hint,
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('تلميح'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _doneHint,
                icon: const Icon(Icons.check),
                label: const Text('أنهيت'),
              ),
            ),
          ] else
            Expanded(
              child: FilledButton.icon(
                onPressed: _reveal,
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('تحقّق'),
              ),
            ),
        ],
      );
    }
    if (mode != 1 && !rated) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('قيّم تسميعك', style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var g = 0; g < 4; g++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: gradeColor(g),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 14),
                      ),
                      onPressed: () => _rate(g),
                      child: Text(_gradeNames[g], style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ),
            ],
          ),
        ],
      );
    }
    return Row(
      children: [
        listenBtn,
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: _next,
            icon: const Icon(Icons.arrow_forward),
            label: Text(last ? 'إنهاء' : 'التالي'),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = queue.length;
    final w = words;
    final shown = revealed ? w.length : (mode == 1 ? hints : (mode == 2 ? min(3, w.length) : 0));
    final fs = 26 * st.quranScale;
    final g = autoG;
    final hintText = mode == 0
        ? 'اقرأ الآية من حفظك بصوتك، ثم اضغط «تحقّق» لترى النص وقيّم نفسك.'
        : (mode == 1
            ? 'اقرأ من حفظك، وإذا توقفت اضغط «تلميح» لتظهر الكلمة التالية. يُحسب التقدير من عدد التلميحات.'
            : 'أكمل الآية بعد الكلمات الظاهرة، ثم اضغط «تحقّق» وقيّم نفسك.');
    return Scaffold(
      appBar: AppBar(
        title: Text('تسميع • ${sr.name}', style: const TextStyle(fontSize: 17)),
        actions: [
          IconButton(
            tooltip: 'سجل الحفظ',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => MemoryPage(st))),
          ),
          PopupMenuButton<int>(
            onSelected: (v) {
              aplayer.stop();
              Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => VoiceTasmeePage(st, sr, cur, opt: opt)));
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0, child: Text('تسميع صوتي (تجريبي)')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('ذاتي')),
                    ButtonSegment(value: 1, label: Text('بالتلميح')),
                    ButtonSegment(value: 2, label: Text('إكمال')),
                  ],
                  selected: {mode},
                  onSelectionChanged: (v) {
                    setState(() {
                      mode = v.first;
                      hints = 0;
                      revealed = false;
                      rated = false;
                      autoG = null;
                    });
                    st.set(() => st.tMode = mode);
                  },
                ),
              ),
            ),
            if (widget.queue == null)
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.flag_outlined, size: 18),
                      label: Text('من الآية ${ar(from + 1)}'),
                      onPressed: () async {
                        final v = await askText(
                            context, 'ابدأ من الآية', 'من ١ إلى ${ar(sr.ayahs.length)}',
                            number: true);
                        final n = int.tryParse(v ?? '');
                        if (n != null && n >= 1 && n <= sr.ayahs.length) {
                          setState(() {
                            from = n - 1;
                            _build();
                          });
                        }
                      },
                    ),
                    for (var i = 0; i < _optLabels.length; i++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: ChoiceChip(
                          label: Text(_optLabels[i]),
                          selected: opt == i,
                          onSelected: (_) => setState(() {
                            opt = i;
                            _build();
                          }),
                        ),
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: (pos + (rated ? 1 : 0)) / total,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text('الآية ${ar(cur + 1)} • ${ar(pos + 1)} من ${ar(total)}',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withAlpha(200),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cs.tertiary.withAlpha(120)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            decoration: BoxDecoration(
                                color: cs.primaryContainer,
                                borderRadius: BorderRadius.circular(10)),
                            child: Text('﴿${ar(cur + 1)}﴾',
                                style: TextStyle(
                                    color: cs.onPrimaryContainer, fontWeight: FontWeight.bold)),
                          ),
                          const Spacer(),
                          if (revealed && g != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                              decoration: BoxDecoration(
                                  color: gradeColor(g), borderRadius: BorderRadius.circular(16)),
                              child: Text(_gradeNames[g],
                                  style: const TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (var i = 0; i < w.length; i++)
                            if (i < shown)
                              Text(
                                w[i],
                                style: TextStyle(
                                  fontFamily: quranFont,
                                  fontSize: fs,
                                  height: 1.9,
                                  color: (mode == 1 && i < hints) ? cs.tertiary : cs.onSurface,
                                ),
                              )
                            else if (st.tBars)
                              _bar(w[i], cs),
                        ],
                      ),
                      if (!revealed) ...[
                        const SizedBox(height: 12),
                        Text(hintText,
                            style: TextStyle(fontSize: 12, height: 1.6, color: cs.onSurfaceVariant)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: _controls(cs),
            ),
          ],
        ),
      ),
    );
  }
}
