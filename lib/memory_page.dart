import 'package:flutter/material.dart';
import 'quran.dart';
import 'store.dart';
import 'tasmee.dart';

/// سجل الحفظ: ما اختبرت نفسك فيه، وما حان موعد مراجعته
class MemoryPage extends StatelessWidget {
  final Store s;
  const MemoryPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('سجل الحفظ')),
      body: FutureBuilder<List<Surah>>(
        future: QuranData.load(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final ss = snap.data!;
          return ListenableBuilder(
            listenable: s,
            builder: (context, _) {
              final tested = <int, List<int>>{};
              s.mem.forEach((k, v) {
                final p = k.split(':');
                if (p.length != 2) return;
                final si = int.tryParse(p[0]);
                final ai = int.tryParse(p[1]);
                if (si == null || ai == null || si < 1 || si > ss.length) return;
                tested.putIfAbsent(si, () => []).add(ai);
              });
              final keys = tested.keys.toList()..sort();
              var strong = 0, totalTested = 0, dueAll = 0;
              for (final si in keys) {
                for (final a in tested[si]!) {
                  totalTested++;
                  if ((s.memGrade(si, a) ?? 0) >= 2) strong++;
                  if (s.memDue(si, a)) dueAll++;
                }
              }
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withAlpha(200),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: cs.tertiary.withAlpha(120)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Stat('اختبرت', totalTested),
                        _Stat('متقنة', strong),
                        _Stat('تستحق المراجعة', dueAll),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (keys.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'لم تبدأ التسميع بعد. افتح أي سورة واضغط أيقونة الميكروفون لتبدأ.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.onSurfaceVariant, height: 1.6),
                      ),
                    ),
                  for (final si in keys) _surahTile(context, cs, ss[si - 1], tested[si]!),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _surahTile(BuildContext context, ColorScheme cs, Surah sr, List<int> ayat) {
    final done = ayat.toSet();
    var strong = 0;
    final due = <int>[];
    for (final a in done) {
      if ((s.memGrade(sr.n, a) ?? 0) >= 2) strong++;
      if (s.memDue(sr.n, a)) due.add(a);
    }
    due.sort();
    final untested = [
      for (var a = 0; a < sr.ayahs.length; a++)
        if (!done.contains(a)) a
    ];
    final start = untested.isEmpty ? 0 : untested.first;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(160),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(sr.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
              Text('${ar(strong)} متقنة من ${ar(sr.ayahs.length)}',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: strong / sr.ayahs.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => TasmeePage(s, sr, start))),
                icon: const Icon(Icons.play_arrow),
                label: const Text('تابع التسميع'),
              ),
              if (due.isNotEmpty)
                TextButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TasmeePage(s, sr, due.first, queue: due))),
                  icon: const Icon(Icons.replay),
                  label: Text('مراجعة (${ar(due.length)})'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(ar(value), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ],
    );
  }
}
