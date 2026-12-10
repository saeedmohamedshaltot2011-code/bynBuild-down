import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

final yt = YoutubeExplode();
const native = MethodChannel('ytsaver/native');
final libraryTick = ValueNotifier<int>(0);
final tabIndex = ValueNotifier<int>(0);
final tasks = ValueNotifier<List<Task>>([]);
final history = ValueNotifier<List<Item>>([]);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadHistory();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'YT Saver',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.red,
          brightness: Brightness.dark,
        ),
        builder: (c, w) =>
            Directionality(textDirection: TextDirection.rtl, child: w!),
        home: const Home(),
      );
}

// ---------------------------------------------------------------- helpers

class AppErr implements Exception {
  final String m;
  AppErr(this.m);
}

String errText(Object e) {
  if (e is AppErr) return e.m;
  final s = e.toString();
  if (s.contains('SocketException') ||
      s.contains('ClientException') ||
      s.contains('Failed host lookup') ||
      s.contains('TimeoutException')) {
    return 'لا يوجد اتصال بالإنترنت';
  }
  if (e is ArgumentError || s.contains('Invalid YouTube')) {
    return 'رابط يوتيوب غير صالح';
  }
  if (s.contains('Unavailable') ||
      s.contains('unplayable') ||
      s.contains('private')) {
    return 'الفيديو غير متاح أو محظور';
  }
  return 'حدث خطأ: $s';
}

String fmtSize(int b) {
  if (b >= 1 << 30) return '${(b / (1 << 30)).toStringAsFixed(2)} GB';
  if (b >= 1 << 20) return '${(b / (1 << 20)).toStringAsFixed(1)} MB';
  return '${(b / 1024).toStringAsFixed(0)} KB';
}

String fmtDur(Duration? d) {
  if (d == null) return '';
  String t(int n) => n.toString().padLeft(2, '0');
  if (d.inHours > 0) {
    return '${d.inHours}:${t(d.inMinutes % 60)}:${t(d.inSeconds % 60)}';
  }
  return '${d.inMinutes}:${t(d.inSeconds % 60)}';
}

String safeName(String s) {
  var r = s
      .replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (r.length > 60) r = r.substring(0, 60).trim();
  return r.isEmpty ? 'video' : r;
}

Future<Directory> clipsDir() async {
  final base = await getApplicationDocumentsDirectory();
  final d = Directory('${base.path}/clips');
  if (!await d.exists()) await d.create(recursive: true);
  return d;
}

Future<(Video, StreamManifest)> fetch(String url) async {
  final id = VideoId(url.trim());
  final v = await yt.videos.get(id);
  final m = await yt.videos.streamsClient.getManifest(id);
  return (v, m);
}

// ---------------------------------------------------------------- history

class Item {
  final String title, label, path;
  final int size, ts;
  final bool app, audio;
  Item({
    required this.title,
    required this.label,
    required this.path,
    required this.size,
    required this.ts,
    required this.app,
    required this.audio,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'label': label,
        'path': path,
        'size': size,
        'ts': ts,
        'app': app,
        'audio': audio,
      };

  factory Item.fromJson(Map<String, dynamic> j) => Item(
        title: j['title'] as String,
        label: j['label'] as String,
        path: j['path'] as String,
        size: j['size'] as int,
        ts: j['ts'] as int,
        app: j['app'] as bool,
        audio: j['audio'] as bool,
      );
}

Future<File> _hFile() async =>
    File('${(await getApplicationDocumentsDirectory()).path}/history.json');

Future<void> loadHistory() async {
  try {
    final f = await _hFile();
    if (!await f.exists()) return;
    final l = jsonDecode(await f.readAsString()) as List;
    history.value = l
        .map((e) => Item.fromJson(e as Map<String, dynamic>))
        .where((i) => !i.app || File(i.path).existsSync())
        .toList();
  } catch (_) {}
}

Future<void> saveHistory() async {
  try {
    final f = await _hFile();
    await f.writeAsString(
        jsonEncode(history.value.map((e) => e.toJson()).toList()));
  } catch (_) {}
}

void removeHistoryPath(String path) {
  history.value = history.value.where((i) => i.path != path).toList();
  saveHistory();
}

// ---------------------------------------------------------------- options

class Opt {
  final String label;
  final int size;
  final int h;
  final bool audio;
  final StreamInfo main;
  final StreamInfo? extra;
  Opt(this.label, this.size, this.h, this.audio, this.main, this.extra);
}

List<Opt> buildOpts(StreamManifest m) {
  final auds = m.audioOnly.where((s) => s.container.name == 'mp4').toList()
    ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
  final best = auds.isEmpty ? null : auds.first;
  final out = <Opt>[];
  final seen = <String>{};
  if (best != null) {
    final vs = m.videoOnly
        .where((s) =>
            s.container.name == 'mp4' && !s.codec.toString().contains('av01'))
        .toList()
      ..sort(
          (a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
    for (final v in vs) {
      if (!seen.add(v.qualityLabel)) continue;
      out.add(Opt(v.qualityLabel, v.size.totalBytes + best.size.totalBytes,
          v.videoResolution.height, false, v, best));
    }
  }
  for (final s in m.muxed) {
    if (!seen.add(s.qualityLabel)) continue;
    out.add(Opt(s.qualityLabel, s.size.totalBytes, s.videoResolution.height,
        false, s, null));
  }
  out.sort((a, b) => b.h.compareTo(a.h));
  if (best != null) {
    out.add(Opt('صوت فقط (M4A)', best.size.totalBytes, 0, true, best, null));
  }
  return out;
}

// ---------------------------------------------------------------- tasks

class Task {
  final String title, label;
  final bool toApp;
  final int total;
  int got = 0;
  bool cancelled = false;
  bool finished = false;
  String? error;
  final progress = ValueNotifier<double>(0);
  final status = ValueNotifier<String>('جارٍ التحميل');
  Task({
    required this.title,
    required this.label,
    required this.toApp,
    required this.total,
  });
}

bool _notifOn = false;

Future<void> syncNotif() async {
  try {
    final act = tasks.value.where((t) => !t.finished).toList();
    if (act.isEmpty) {
      if (_notifOn) {
        _notifOn = false;
        await native.invokeMethod('notifStop');
      }
      return;
    }
    final sum = act.fold<double>(0, (a, t) => a + t.progress.value);
    final pct = (sum / act.length * 100).round();
    final title = act.length == 1 ? act.first.title : '${act.length} تحميلات';
    _notifOn = true;
    await native.invokeMethod('notifShow', {'title': title, 'percent': pct});
  } catch (_) {}
}

void _removeTask(Task t) {
  tasks.value = tasks.value.where((x) => x != t).toList();
}

Future<void> startTask(Video v, Opt o, bool toApp) async {
  final t = Task(
    title: v.title,
    label: o.label,
    toApp: toApp,
    total: o.size > 0 ? o.size : 1,
  );
  tasks.value = [t, ...tasks.value];
  try {
    await native.invokeMethod('ensureNotif');
  } catch (_) {}
  syncNotif();
  try {
    final item = await runDownload(t, v, o);
    history.value = [item, ...history.value];
    await saveHistory();
    _removeTask(t);
    if (toApp) libraryTick.value++;
  } catch (e) {
    if (t.cancelled) {
      _removeTask(t);
    } else {
      t.error = errText(e);
      t.status.value = 'فشل';
    }
  } finally {
    t.finished = true;
    tasks.value = [...tasks.value];
    syncNotif();
  }
}

Future<Item> runDownload(Task t, Video v, Opt o) async {
  if (!t.toApp) {
    final ok = await native.invokeMethod<bool>('ensureStorage') ?? false;
    if (!ok) throw AppErr('تم رفض صلاحية التخزين');
  }
  final tmp = await getTemporaryDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final ext = o.audio ? 'm4a' : 'mp4';
  final base = safeName(v.title);
  final name = o.audio ? '$base.$ext' : '$base ${o.label}.$ext';
  final File out = t.toApp
      ? File('${(await clipsDir()).path}/$name')
      : File('${tmp.path}/out_$stamp.$ext');
  final temps = <File>[];
  var last = -1;

  Future<void> dl(StreamInfo s, File f) async {
    final sink = f.openWrite();
    try {
      await for (final c in yt.videos.streamsClient.get(s)) {
        if (t.cancelled) throw AppErr('أُلغي التحميل');
        sink.add(c);
        t.got += c.length;
        final pc = (t.got * 100 ~/ t.total).clamp(0, 100).toInt();
        if (pc != last) {
          last = pc;
          t.progress.value = pc / 100 * 0.97;
          syncNotif();
        }
      }
    } finally {
      await sink.close();
    }
  }

  try {
    if (o.extra == null) {
      await dl(o.main, out);
    } else {
      final vf = File('${tmp.path}/v_$stamp.mp4');
      final af = File('${tmp.path}/a_$stamp.m4a');
      temps.addAll([vf, af]);
      await dl(o.main, vf);
      await dl(o.extra!, af);
      t.status.value = 'جارٍ الدمج...';
      await native.invokeMethod(
          'mux', {'video': vf.path, 'audio': af.path, 'out': out.path});
    }
    if (t.cancelled) throw AppErr('أُلغي التحميل');
    var path = out.path;
    if (!t.toApp) {
      t.status.value = 'جارٍ الحفظ في المعرض...';
      path = await native.invokeMethod<String>('save', {
            'path': out.path,
            'name': name,
            'mime': o.audio ? 'audio/mp4' : 'video/mp4',
          }) ??
          '';
    }
    t.progress.value = 1;
    return Item(
      title: v.title,
      label: o.label,
      path: path,
      size: o.size,
      ts: DateTime.now().millisecondsSinceEpoch,
      app: t.toApp,
      audio: o.audio,
    );
  } catch (e) {
    if (t.toApp && await out.exists()) await out.delete();
    rethrow;
  } finally {
    for (final f in temps) {
      if (await f.exists()) await f.delete();
    }
    if (!t.toApp && await out.exists()) await out.delete();
  }
}

// ---------------------------------------------------------------- shell

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  @override
  void initState() {
    super.initState();
    tabIndex.addListener(_r);
  }

  void _r() => setState(() {});

  @override
  void dispose() {
    tabIndex.removeListener(_r);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('YT Saver'), centerTitle: true),
      body: IndexedStack(
        index: tabIndex.value,
        children: const [
          SearchPage(),
          DownloadsPage(),
          LibraryPage(),
          WatchPage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex.value,
        onDestinationSelected: (v) => tabIndex.value = v,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'بحث'),
          NavigationDestination(icon: Icon(Icons.download), label: 'تحميل'),
          NavigationDestination(
              icon: Icon(Icons.cloud_download), label: 'سحابية'),
          NavigationDestination(
              icon: Icon(Icons.play_circle), label: 'مشاهدة'),
        ],
      ),
    );
  }
}

class VideoCard extends StatelessWidget {
  final Video v;
  const VideoCard(this.v, {super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.network(
            v.thumbnails.highResUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                const Center(child: Icon(Icons.movie, size: 48)),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${v.author} • ${fmtDur(v.duration)}',
                style: const TextStyle(color: Colors.grey)),
          ]),
        ),
      ]),
    );
  }
}

class UrlBar extends StatelessWidget {
  final TextEditingController ctrl;
  final bool loading;
  final VoidCallback onGo;
  const UrlBar(this.ctrl, this.loading, this.onGo, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      TextField(
        controller: ctrl,
        textDirection: TextDirection.ltr,
        keyboardType: TextInputType.url,
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          hintText: 'الصق رابط يوتيوب',
          suffixIcon: IconButton(
            icon: const Icon(Icons.paste),
            onPressed: () async {
              final d = await Clipboard.getData('text/plain');
              if (d?.text != null) ctrl.text = d!.text!;
            },
          ),
        ),
        onSubmitted: (_) => onGo(),
      ),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: loading ? null : onGo,
          icon: loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.search),
          label: const Text('بحث'),
        ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- search

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final ctrl = TextEditingController();
  Video? video;
  List<Opt> opts = [];
  bool loading = false;
  bool toApp = false;
  String? error;

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
      video = null;
      opts = [];
    });
    try {
      final (v, m) = await fetch(ctrl.text);
      final o = buildOpts(m);
      if (!mounted) return;
      setState(() {
        video = v;
        opts = o;
        if (o.isEmpty) error = 'لا توجد صيغ متاحة لهذا الفيديو';
      });
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _download(Opt o) {
    startTask(video!, o, toApp);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('بدأ التحميل')));
    tabIndex.value = 1;
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      UrlBar(ctrl, loading, _search),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(error!, style: const TextStyle(color: Colors.redAccent)),
        ),
      if (video != null) ...[
        const SizedBox(height: 12),
        VideoCard(video!),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                  value: false,
                  icon: Icon(Icons.photo_library),
                  label: Text('المعرض')),
              ButtonSegment(
                  value: true,
                  icon: Icon(Icons.cloud_download),
                  label: Text('مقاطع سحابية')),
            ],
            selected: {toApp},
            onSelectionChanged: (s) => setState(() => toApp = s.first),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            toApp
                ? 'تُحفظ داخل التطبيق ولا تظهر في المعرض'
                : 'تُحفظ في المعرض (Movies/YTSaver)',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ),
        for (final o in opts)
          Card(
            child: ListTile(
              leading: Icon(o.audio ? Icons.audiotrack : Icons.videocam),
              title: Text(o.label),
              subtitle: Text(fmtSize(o.size)),
              trailing: const Icon(Icons.download),
              onTap: () => _download(o),
            ),
          ),
      ],
    ]);
  }
}

// ---------------------------------------------------------------- downloads

class DownloadsPage extends StatelessWidget {
  const DownloadsPage({super.key});

  Future<void> _delete(BuildContext context, Item i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(i.app ? 'حذف الملف؟' : 'إزالة من القائمة؟'),
        content: Text(i.app
            ? i.title
            : 'سيبقى الملف في المعرض، وتُزال فقط من هذه القائمة.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(i.app ? 'حذف' : 'إزالة')),
        ],
      ),
    );
    if (ok != true) return;
    if (i.app) {
      final f = File(i.path);
      if (await f.exists()) await f.delete();
      libraryTick.value++;
    }
    removeHistoryPath(i.path);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Task>>(
      valueListenable: tasks,
      builder: (context, ts, _) => ValueListenableBuilder<List<Item>>(
        valueListenable: history,
        builder: (context, hs, _) {
          if (ts.isEmpty && hs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لم تُحمّل أي فيديو بعد.',
                    textAlign: TextAlign.center),
              ),
            );
          }
          return ListView(padding: const EdgeInsets.all(12), children: [
            if (ts.isNotEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('جارٍ التحميل',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            for (final t in ts) TaskTile(t),
            if (hs.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text('تم تحميلها (${hs.length})',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            for (final i in hs)
              Card(
                child: ListTile(
                  leading: Icon(i.audio
                      ? Icons.audiotrack
                      : (i.app ? Icons.cloud_done : Icons.photo_library)),
                  title:
                      Text(i.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                      '${i.label} • ${fmtSize(i.size)} • ${i.app ? 'سحابية' : 'المعرض'} • ${_date(i.ts)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, i),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => i.app
                          ? PlayerPage(title: i.title, file: File(i.path))
                          : PlayerPage(title: i.title, uri: i.path),
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }

  static String _date(int ts) {
    final d = DateTime.fromMillisecondsSinceEpoch(ts);
    return '${d.year}/${d.month}/${d.day}';
  }
}

class TaskTile extends StatelessWidget {
  final Task t;
  const TaskTile(this.t, {super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: AnimatedBuilder(
          animation: Listenable.merge([t.progress, t.status]),
          builder: (context, _) {
            final failed = t.error != null;
            final pct = (t.progress.value * 100).toInt();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('${t.title} • ${t.label}',
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
                IconButton(
                  icon: Icon(failed ? Icons.close : Icons.cancel_outlined),
                  onPressed: () {
                    if (failed) {
                      _removeTask(t);
                    } else {
                      t.cancelled = true;
                      t.status.value = 'جارٍ الإلغاء...';
                    }
                  },
                ),
              ]),
              if (failed)
                Text(t.error!, style: const TextStyle(color: Colors.redAccent))
              else ...[
                LinearProgressIndicator(
                    value: t.progress.value > 0 ? t.progress.value : null),
                const SizedBox(height: 6),
                Text(
                    '${t.status.value} • $pct% • ${fmtSize(t.got)} / ${fmtSize(t.total)}',
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ]);
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- library

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  Future<List<File>> _list() async {
    final d = await clipsDir();
    final files = d
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.mp4') || f.path.endsWith('.m4a'))
        .toList();
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: libraryTick,
      builder: (context, _, __) => FutureBuilder<List<File>>(
        future: _list(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final files = snap.data!;
          if (files.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لا توجد مقاطع بعد.\nاختر "مقاطع سحابية" عند التحميل لتُحفظ هنا داخل التطبيق.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            itemCount: files.length,
            itemBuilder: (context, i) {
              final f = files[i];
              final n = f.path.split('/').last;
              final isAudio = n.endsWith('.m4a');
              return ListTile(
                leading: Icon(isAudio ? Icons.audiotrack : Icons.movie),
                title: Text(n, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(fmtSize(f.lengthSync())),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('حذف المقطع؟'),
                        content: Text(n),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: const Text('إلغاء')),
                          FilledButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('حذف')),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await f.delete();
                      removeHistoryPath(f.path);
                      libraryTick.value++;
                    }
                  },
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => PlayerPage(title: n, file: f)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- watch

class WatchPage extends StatefulWidget {
  const WatchPage({super.key});
  @override
  State<WatchPage> createState() => _WatchPageState();
}

class _WatchPageState extends State<WatchPage> {
  final ctrl = TextEditingController();
  Video? video;
  List<MuxedStreamInfo> list = [];
  bool loading = false;
  String? error;

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    setState(() {
      loading = true;
      error = null;
      video = null;
      list = [];
    });
    try {
      final (v, m) = await fetch(ctrl.text);
      final l = m.muxed.toList()
        ..sort((a, b) =>
            b.videoResolution.height.compareTo(a.videoResolution.height));
      if (!mounted) return;
      setState(() {
        video = v;
        list = l;
        if (l.isEmpty) error = 'لا يمكن بث هذا الفيديو';
      });
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('شاهد مباشرة بدون تحميل ولا يستهلك مساحة تخزين.',
          style: TextStyle(color: Colors.grey)),
      const SizedBox(height: 8),
      UrlBar(ctrl, loading, _search),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(error!, style: const TextStyle(color: Colors.redAccent)),
        ),
      if (video != null) ...[
        const SizedBox(height: 12),
        VideoCard(video!),
        for (final s in list)
          Card(
            child: ListTile(
              leading: const Icon(Icons.play_arrow),
              title: Text('تشغيل ${s.qualityLabel}'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      PlayerPage(title: video!.title, url: s.url.toString()),
                ),
              ),
            ),
          ),
      ],
    ]);
  }
}

// ---------------------------------------------------------------- player

class PlayerPage extends StatefulWidget {
  final String title;
  final File? file;
  final String? url;
  final String? uri;
  const PlayerPage(
      {super.key, required this.title, this.file, this.url, this.uri});
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late final VideoPlayerController c;
  bool ready = false;
  String? err;

  @override
  void initState() {
    super.initState();
    if (widget.file != null) {
      c = VideoPlayerController.file(widget.file!);
    } else if (widget.uri != null) {
      c = widget.uri!.startsWith('content://')
          ? VideoPlayerController.contentUri(Uri.parse(widget.uri!))
          : VideoPlayerController.file(File(widget.uri!));
    } else {
      c = VideoPlayerController.networkUrl(Uri.parse(widget.url!));
    }
    _init();
  }

  Future<void> _init() async {
    try {
      await c.initialize();
      if (!mounted) return;
      setState(() => ready = true);
      await c.play();
    } catch (e) {
      if (mounted) setState(() => err = 'تعذر تشغيل المقطع (ربما حُذف الملف)');
    }
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  void _seek(int sec) {
    final p = c.value.position + Duration(seconds: sec);
    c.seekTo(p < Duration.zero ? Duration.zero : p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title:
              Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: err != null
            ? Center(child: Text(err!))
            : !ready
                ? const Center(child: CircularProgressIndicator())
                : ValueListenableBuilder<VideoPlayerValue>(
                    valueListenable: c,
                    builder: (context, v, _) => Column(children: [
                      Expanded(
                        child: Center(
                          child: v.size.width == 0
                              ? const Icon(Icons.music_note, size: 96)
                              : AspectRatio(
                                  aspectRatio: v.aspectRatio,
                                  child: VideoPlayer(c)),
                        ),
                      ),
                      if (v.isBuffering) const LinearProgressIndicator(),
                      VideoProgressIndicator(c,
                          allowScrubbing: true,
                          padding: const EdgeInsets.all(16)),
                      Text('${fmtDur(v.position)} / ${fmtDur(v.duration)}'),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                              iconSize: 36,
                              icon: const Icon(Icons.replay_10),
                              onPressed: () => _seek(-10)),
                          IconButton(
                            iconSize: 56,
                            icon: Icon(v.isPlaying
                                ? Icons.pause_circle
                                : Icons.play_circle),
                            onPressed: () =>
                                v.isPlaying ? c.pause() : c.play(),
                          ),
                          IconButton(
                              iconSize: 36,
                              icon: const Icon(Icons.forward_10),
                              onPressed: () => _seek(10)),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ]),
                  ),
      ),
    );
  }
}
