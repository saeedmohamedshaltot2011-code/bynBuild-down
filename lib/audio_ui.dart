import 'package:flutter/material.dart';
import 'quran.dart';
import 'reciters.dart';
import 'store.dart';

const quranFont = 'AmiriQuran';

String fmtDur(Duration d) {
  final s = (d.inSeconds % 60).toString().padLeft(2, '0');
  if (d.inHours > 0) return '${d.inHours}:${(d.inMinutes % 60).toString().padLeft(2, '0')}:$s';
  return '${d.inMinutes}:$s';
}

void snack(BuildContext c, String t) {
  if (!c.mounted) return;
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(t)));
}

/// تلاوة آية بآية من الآية [ai] إلى [endExclusive]
Future<void> startAyahAudio(Store s, Surah sr, int ai, int endExclusive) {
  if (!aplayer.active) {
    aplayer.repeatMode = s.aRepeat;
    aplayer.rate = s.aRate;
  }
  return aplayer.start(sr.n, ai, endExclusive, s.ayahFolder, s.ayahName);
}

Color barFg(BuildContext c) =>
    Theme.of(c).appBarTheme.foregroundColor ?? Theme.of(c).colorScheme.onSurface;

Future<void> playSurah(BuildContext context, Store s, Surah sr) async {
  try {
    final rs = await Reciters.load();
    final (r, m) = Reciters.resolve(rs, s);
    if (s.reciterId != r.id || s.moshafId != m.id) {
      s.set(() {
        s.reciterId = r.id;
        s.moshafId = m.id;
        s.reciterName = r.name;
      });
    }
    if (!m.surahs.contains(sr.n)) {
      snack(context, 'هذه السورة غير متوفرة بصوت ${r.name} في هذه الرواية');
      return;
    }
    await qplayer.play(sr.n, r.name, m.server);
  } catch (_) {
    snack(context, 'تعذّر تحميل قائمة القرّاء');
  }
}

BoxDecoration _barDeco(ColorScheme cs) => BoxDecoration(
      color: cs.surfaceContainer,
      border: Border(top: BorderSide(color: cs.tertiary.withAlpha(120))),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
    );

/// الشريط السفلي: تلاوة آية بآية إن كانت تعمل، وإلا تلاوة السورة
class BottomPlayer extends StatelessWidget {
  final Store s;
  final Surah surah;
  const BottomPlayer(this.s, this.surah, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: aplayer,
        builder: (_, __) => aplayer.active ? AyahBar(s) : PlayerBar(s, surah),
      );
}

class AyahBar extends StatelessWidget {
  final Store s;
  const AyahBar(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: aplayer,
      builder: (context, _) {
        final ss = QuranData.cached;
        final sn = (ss != null && aplayer.surah >= 1 && aplayer.surah <= ss.length)
            ? ss[aplayer.surah - 1].name
            : 'سورة ${ar(aplayer.surah)}';
        final rep = const ['١×', '٣×', '∞'][aplayer.repeatMode];
        final r = aplayer.rate;
        final rate = r == r.roundToDouble() ? '${r.toInt()}' : '$r';
        return Container(
          decoration: _barDeco(cs),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(Icons.graphic_eq, color: cs.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$sn • الآية ${ar(aplayer.ayah + 1)}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(aplayer.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      IconButton(
                          tooltip: 'إيقاف',
                          icon: const Icon(Icons.close),
                          onPressed: aplayer.stop),
                    ],
                  ),
                  if (aplayer.error != null)
                    Text(aplayer.error!, style: TextStyle(fontSize: 12, color: cs.error)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ActionChip(label: Text('تكرار $rep'), onPressed: aplayer.cycleRepeat),
                      IconButton.filledTonal(
                          onPressed: aplayer.prev, icon: const Icon(Icons.skip_previous)),
                      IconButton.filled(
                        iconSize: 28,
                        onPressed: aplayer.toggle,
                        icon: aplayer.loading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 3))
                            : Icon(aplayer.playing ? Icons.pause : Icons.play_arrow),
                      ),
                      IconButton.filledTonal(
                          onPressed: aplayer.next, icon: const Icon(Icons.skip_next)),
                      ActionChip(label: Text('سرعة $rate×'), onPressed: aplayer.cycleRate),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class PlayerBar extends StatelessWidget {
  final Store s;
  final Surah surah;
  const PlayerBar(this.s, this.surah, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([qplayer, s]),
      builder: (context, _) {
        final mine = qplayer.surah == surah.n;
        final dur = mine ? qplayer.dur : Duration.zero;
        final pos = mine ? qplayer.pos : Duration.zero;
        final busy = mine && qplayer.loading;
        return Container(
          decoration: _barDeco(cs),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (mine && dur.inMilliseconds > 0)
                    Row(
                      children: [
                        Text(fmtDur(pos), style: const TextStyle(fontSize: 12)),
                        Expanded(
                          child: Slider(
                            value: pos.inMilliseconds.clamp(0, dur.inMilliseconds).toDouble(),
                            max: dur.inMilliseconds.toDouble(),
                            onChanged: (v) => qplayer.seek(Duration(milliseconds: v.round())),
                          ),
                        ),
                        Text(fmtDur(dur), style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  if (mine && qplayer.error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(qplayer.error!, style: TextStyle(fontSize: 12, color: cs.error)),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => ReciterPage(s))),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('القارئ',
                                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                              Text(
                                s.reciterName.isEmpty ? 'اضغط لاختيار القارئ' : s.reciterName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton.filled(
                        iconSize: 28,
                        onPressed: busy
                            ? null
                            : () {
                                if (mine && (qplayer.playing || dur.inMilliseconds > 0)) {
                                  qplayer.toggle();
                                } else {
                                  playSurah(context, s, surah);
                                }
                              },
                        icon: busy
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 3))
                            : Icon(mine && qplayer.playing ? Icons.pause : Icons.play_arrow),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class ReciterPage extends StatelessWidget {
  final Store s;
  const ReciterPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('القرّاء'),
          centerTitle: true,
          bottom: TabBar(
            labelColor: barFg(context),
            unselectedLabelColor: barFg(context).withAlpha(170),
            indicatorColor: Theme.of(context).colorScheme.tertiary,
            tabs: const [Tab(text: 'سورة كاملة'), Tab(text: 'آية بآية')],
          ),
        ),
        body: TabBarView(children: [_SurahTab(s), _AyahTab(s)]),
      ),
    );
  }
}

class _AyahTab extends StatelessWidget {
  final Store s;
  const _AyahTab(this.s);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return FutureBuilder<List<AyahReciter>>(
      future: AyahReciters.load(),
      builder: (context, snap) {
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final list = snap.data!;
        return ListenableBuilder(
          listenable: s,
          builder: (context, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                child: Text(
                    'تلاوة آية بآية مع تتبّع الآية الجارية • ${ar(list.length)} قارئ',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              ),
              for (final r in list)
                ListTile(
                  selected: r.folder == s.ayahFolder,
                  leading: CircleAvatar(
                    backgroundColor: cs.primaryContainer,
                    child: Text(r.name.substring(0, 1),
                        style: TextStyle(color: cs.onPrimaryContainer)),
                  ),
                  title: Text(r.name),
                  trailing: r.folder == s.ayahFolder
                      ? Icon(Icons.check_circle, color: cs.primary)
                      : null,
                  onTap: () {
                    s.set(() {
                      s.ayahFolder = r.folder;
                      s.ayahName = r.name;
                    });
                    Navigator.pop(context);
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SurahTab extends StatefulWidget {
  final Store s;
  const _SurahTab(this.s);
  @override
  State<_SurahTab> createState() => _SurahTabState();
}

class _SurahTabState extends State<_SurahTab> {
  List<Reciter>? all;
  String q = '';
  bool refreshing = false;

  @override
  void initState() {
    super.initState();
    Reciters.load().then((v) {
      if (mounted) setState(() => all = v);
    });
  }

  void _pick(Reciter r, Moshaf m) {
    widget.s.set(() {
      widget.s.reciterId = r.id;
      widget.s.moshafId = m.id;
      widget.s.reciterName = r.name;
    });
    Navigator.pop(context);
  }

  void _choose(Reciter r) {
    if (r.moshafs.length == 1) {
      _pick(r, r.moshafs.first);
      return;
    }
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(r.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            for (final m in r.moshafs)
              ListTile(
                title: Text(m.name),
                subtitle: Text('${ar(m.surahs.length)} سورة'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pick(r, m);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    setState(() => refreshing = true);
    final ok = await Reciters.refresh();
    final rs = await Reciters.load();
    if (!mounted) return;
    setState(() {
      refreshing = false;
      all = rs;
    });
    snack(context, ok ? 'تم تحديث القائمة' : 'تعذّر التحديث، تم استخدام القائمة المحفوظة');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (all == null) return const Center(child: CircularProgressIndicator());
    final nq = norm(q);
    final list = all!.where((r) => nq.isEmpty || norm(r.name).contains(nq)).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => q = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن قارئ',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: cs.surfaceContainerHighest.withAlpha(160),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'تحديث القائمة',
                icon: refreshing
                    ? const SizedBox(
                        width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.refresh),
                onPressed: refreshing ? null : _refresh,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text('${ar(list.length)} قارئ',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final r = list[i];
              final on = r.id == widget.s.reciterId;
              return ListTile(
                selected: on,
                leading: CircleAvatar(
                  backgroundColor: cs.primaryContainer,
                  child: Text(r.name.substring(0, 1),
                      style: TextStyle(color: cs.onPrimaryContainer)),
                ),
                title: Text(r.name),
                subtitle: Text(r.moshafs.length > 1
                    ? '${ar(r.moshafs.length)} روايات ومصاحف'
                    : r.moshafs.first.name),
                trailing: on ? Icon(Icons.check_circle, color: cs.primary) : null,
                onTap: () => _choose(r),
              );
            },
          ),
        ),
      ],
    );
  }
}
