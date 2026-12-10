import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

final yt = YoutubeExplode();
const native = MethodChannel('ytsaver/native');
final libraryTick = ValueNotifier<int>(0);

void main() => runApp(const App());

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

Future<void> runDownload(
    Video v, Opt o, bool toApp, void Function(double) onP) async {
  if (!toApp) {
    final ok = await native.invokeMethod<bool>('ensureStorage') ?? false;
    if (!ok) throw AppErr('تم رفض صلاحية التخزين');
  }
  final tmp = await getTemporaryDirectory();
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final ext = o.audio ? 'm4a' : 'mp4';
  final base = safeName(v.title);
  final name = o.audio ? '$base.$ext' : '$base ${o.label}.$ext';
  final File out;
  if (toApp) {
    out = File('${(await clipsDir()).path}/$name');
  } else {
    out = File('${tmp.path}/out_$stamp.$ext');
  }
  final temps = <File>[];
  var got = 0;
  var last = -1;
  final total = o.size > 0 ? o.size : 1;

  Future<void> dl(StreamInfo s, File f) async {
    final sink = f.openWrite();
    try {
      await for (final c in yt.videos.streamsClient.get(s)) {
        sink.add(c);
        got += c.length;
        final pc = (got * 100 ~/ total).clamp(0, 100).toInt();
        if (pc != last) {
          last = pc;
          onP(pc / 100 * 0.97);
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
      await native.invokeMethod(
          'mux', {'video': vf.path, 'audio': af.path, 'out': out.path});
    }
    if (!toApp) {
      await native.invokeMethod('save', {
        'path': out.path,
        'name': name,
        'mime': o.audio ? 'audio/mp4' : 'video/mp4',
      });
    }
    onP(1);
    if (toApp) libraryTick.value++;
  } catch (e) {
    if (toApp && await out.exists()) await out.delete();
    rethrow;
  } finally {
    for (final f in temps) {
      if (await f.exists()) await f.delete();
    }
    if (!toApp && await out.exists()) await out.delete();
  }
}

// ---------------------------------------------------------------- shell

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('YT Saver'), centerTitle: true),
      body: IndexedStack(
        index: i,
        children: const [DownloadPage(), LibraryPage(), WatchPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.download), label: 'تحميل'),
          NavigationDestination(
              icon: Icon(Icons.cloud_download), label: 'مقاطع سحابية'),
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

// ---------------------------------------------------------------- download

class DownloadPage extends StatefulWidget {
  const DownloadPage({super.key});
  @override
  State<DownloadPage> createState() => _DownloadPageState();
}

class _DownloadPageState extends State<DownloadPage> {
  final ctrl = TextEditingController();
  Video? video;
  List<Opt> opts = [];
  bool loading = false;
  bool toApp = false;
  double? progress;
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

  Future<void> _download(Opt o) async {
    setState(() {
      progress = 0;
      error = null;
    });
    try {
      await runDownload(video!, o, toApp, (p) {
        if (mounted) setState(() => progress = p);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                toApp ? 'تم الحفظ في مقاطع سحابية' : 'تم الحفظ في المعرض')));
      }
    } catch (e) {
      if (mounted) setState(() => error = errText(e));
    } finally {
      if (mounted) setState(() => progress = null);
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = progress != null;
    return ListView(padding: const EdgeInsets.all(16), children: [
      UrlBar(ctrl, loading || busy, _search),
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
            onSelectionChanged:
                busy ? null : (s) => setState(() => toApp = s.first),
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
        if (busy) ...[
          LinearProgressIndicator(value: progress),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('${((progress ?? 0) * 100).toInt()}%'),
          ),
        ],
        for (final o in opts)
          Card(
            child: ListTile(
              leading: Icon(o.audio ? Icons.audiotrack : Icons.videocam),
              title: Text(o.label),
              subtitle: Text(fmtSize(o.size)),
              trailing: const Icon(Icons.download),
              enabled: !busy,
              onTap: busy ? null : () => _download(o),
            ),
          ),
      ],
    ]);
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
                  builder: (_) => PlayerPage(
                      title: video!.title, url: s.url.toString()),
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
  const PlayerPage({super.key, required this.title, this.file, this.url});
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
    c = widget.file != null
        ? VideoPlayerController.file(widget.file!)
        : VideoPlayerController.networkUrl(Uri.parse(widget.url!));
    _init();
  }

  Future<void> _init() async {
    try {
      await c.initialize();
      if (!mounted) return;
      setState(() => ready = true);
      await c.play();
    } catch (e) {
      if (mounted) setState(() => err = 'تعذر تشغيل المقطع');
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
          title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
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
