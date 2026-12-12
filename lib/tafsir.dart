import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'audio_ui.dart';
import 'quran.dart';
import 'store.dart';

class TafsirPage extends StatefulWidget {
  final Store s;
  final Surah surah;
  final int start;
  const TafsirPage(this.s, this.surah, this.start, {super.key});
  @override
  State<TafsirPage> createState() => _TafsirPageState();
}

class _TafsirPageState extends State<TafsirPage> {
  late final PageController pc;
  late int cur;
  List<String>? texts;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    cur = widget.start.clamp(0, widget.surah.ayahs.length - 1);
    pc = PageController(initialPage: cur);
    _load();
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/tafsir/${widget.surah.n}.json');
      final l = (jsonDecode(raw) as List).map((e) => e.toString()).toList();
      if (mounted) setState(() => texts = l);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  void _go(int i) {
    if (i < 0 || i >= widget.surah.ayahs.length) return;
    pc.animateToPage(i, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sr = widget.surah;
    final total = sr.ayahs.length;
    return Scaffold(
      appBar: AppBar(
        title: Text('تفسير ابن كثير • ${sr.name}', style: const TextStyle(fontSize: 16)),
        centerTitle: true,
      ),
      body: failed
          ? const Center(child: Text('التفسير غير متوفر لهذه السورة'))
          : texts == null
              ? const Center(child: CircularProgressIndicator())
              : PageView.builder(
                  controller: pc,
                  itemCount: total,
                  onPageChanged: (i) => setState(() => cur = i),
                  itemBuilder: (_, i) {
                    final t = texts!;
                    var j = i;
                    while (j >= 0 && (j >= t.length || t[j].trim().isEmpty)) {
                      j--;
                    }
                    final body = j >= 0 ? t[j] : '';
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer.withAlpha(150),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text.rich(
                            TextSpan(children: [
                              TextSpan(text: sr.ayahs[i].text),
                              TextSpan(
                                  text: ' ﴿${ar(i + 1)}﴾',
                                  style: TextStyle(color: cs.primary)),
                            ]),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: quranFont,
                                fontSize: 26 * widget.s.quranScale,
                                height: 2.0,
                                color: cs.onSurface),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (body.isEmpty)
                          Text('لا يوجد تفسير مستقل لهذه الآية.',
                              style: TextStyle(color: cs.onSurfaceVariant))
                        else ...[
                          if (j != i)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                  'هذا التفسير يشمل الآيات من ${ar(j + 1)} إلى ما بعدها.',
                                  style: TextStyle(fontSize: 12, color: cs.primary)),
                            ),
                          SelectableText(
                            body,
                            textAlign: TextAlign.justify,
                            style: TextStyle(fontSize: 18 * widget.s.textScale, height: 1.9),
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            children: [
              IconButton.filledTonal(
                  onPressed: cur > 0 ? () => _go(cur - 1) : null,
                  icon: const Icon(Icons.chevron_right)),
              Expanded(
                child: Text('الآية ${ar(cur + 1)} من ${ar(total)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              IconButton.filledTonal(
                  onPressed: cur < total - 1 ? () => _go(cur + 1) : null,
                  icon: const Icon(Icons.chevron_left)),
            ],
          ),
        ),
      ),
    );
  }
}
