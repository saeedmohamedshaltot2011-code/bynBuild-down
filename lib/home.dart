import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'settings.dart';
import 'store.dart';
import 'tasbih_skins.dart';

class Home extends StatelessWidget {
  final Store s;
  const Home(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final len = s.sel.length;
    final fs = (len > 50 ? 20.0 : len > 28 ? 23.0 : 28.0) * s.textScale;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          scrolledUnderElevation: 0,
          centerTitle: true,
          title: const Text('المسبحة', style: TextStyle(fontWeight: FontWeight.bold)),
          leading: IconButton(
            tooltip: 'الإعدادات',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => SettingsPage(s))),
          ),
          actions: [
            IconButton(
              tooltip: 'الصوت',
              icon: Icon(s.soundOn ? Icons.volume_up_outlined : Icons.volume_off_outlined),
              onPressed: () => s.set(() => s.soundOn = !s.soundOn),
            ),
          ],
        ),
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [cs.primaryContainer.withAlpha(140), cs.surface, cs.surface],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                children: [
                  InfoStrip(s),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _Stat('اليوم', s.today)),
                      const SizedBox(width: 10),
                      Expanded(child: _Stat('الإجمالي', s.total)),
                      const SizedBox(width: 10),
                      Expanded(child: _Stat('جولات الذكر', s.rounds)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: Colors.transparent,
                    child: Ink(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [cs.primary, Color.alphaBlend(cs.tertiary.withAlpha(110), cs.primary)],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                              color: cs.primary.withAlpha(70),
                              blurRadius: 20,
                              offset: const Offset(0, 8)),
                        ],
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(28),
                        onTap: () => pickDhikr(context, s),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                          child: Column(
                            children: [
                              Text(
                                s.sel,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: fs,
                                    height: 1.7,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onPrimary),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.swap_horiz, size: 18, color: cs.onPrimary.withAlpha(200)),
                                  const SizedBox(width: 4),
                                  Text('تغيير الذكر',
                                      style: TextStyle(
                                          fontSize: 12, color: cs.onPrimary.withAlpha(200))),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  s.skin == 0 ? BeadsTasbih(s) : (s.skin == 1 ? TapRing(s) : DigitalTasbih(s)),
                  const SizedBox(height: 10),
                  Text('اضغط على الدائرة للتسبيح',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withAlpha(180),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Action(Icons.undo, 'تراجع', s.undo),
                        _Action(Icons.menu_book_outlined, 'الذكر', () => pickDhikr(context, s)),
                        _Action(Icons.flag_outlined, s.target == 0 ? 'الهدف: مفتوح' : 'الهدف: ${s.target}',
                            () => pickTarget(context, s)),
                        _Action(Icons.restart_alt, 'تصفير', () => confirmReset(context, s)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(180),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(onPressed: onTap, icon: Icon(icon), iconSize: 24),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class TapRing extends StatefulWidget {
  final Store s;
  const TapRing(this.s, {super.key});
  @override
  State<TapRing> createState() => _TapRingState();
}

class _TapRingState extends State<TapRing> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final cs = Theme.of(context).colorScheme;
    final size = (MediaQuery.of(context).size.width * 0.8).clamp(220.0, 330.0);
    final inner = size * 0.68;
    final n = s.target == 0 ? 33 : (s.target <= 40 ? s.target : 33);
    final filled = s.target == 0
        ? (s.inRound % 33 == 0 && s.inRound > 0 ? 33 : s.inRound % 33)
        : (s.inRound * n / s.target).floor();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: s.tap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: BeadsPainter(n, filled, cs.primary, cs.outlineVariant),
            ),
            AnimatedScale(
              scale: down ? 0.94 : 1,
              duration: const Duration(milliseconds: 90),
              child: Container(
                width: inner,
                height: inner,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.4),
                    radius: 1.0,
                    colors: [Color.alphaBlend(Colors.white.withAlpha(55), cs.primary), cs.primary],
                  ),
                  border: Border.all(color: Colors.white.withAlpha(60), width: 2),
                  boxShadow: [
                    BoxShadow(
                        color: cs.primary.withAlpha(100),
                        blurRadius: 30,
                        offset: const Offset(0, 12)),
                  ],
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: inner * 0.75,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 150),
                            transitionBuilder: (c, a) => ScaleTransition(
                              scale: Tween<double>(begin: 0.8, end: 1).animate(a),
                              child: FadeTransition(opacity: a, child: c),
                            ),
                            child: Text(
                              '${s.inRound}',
                              key: ValueKey(s.count),
                              style: TextStyle(
                                  fontSize: 72,
                                  fontWeight: FontWeight.bold,
                                  color: cs.onPrimary),
                            ),
                          ),
                        ),
                      ),
                      if (s.roundDone)
                        Text('اكتملت الجولة',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600, color: cs.onPrimary))
                      else if (s.target > 0)
                        Text('من ${s.target}',
                            style: TextStyle(fontSize: 14, color: cs.onPrimary.withAlpha(210))),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BeadsPainter extends CustomPainter {
  final int n, filled;
  final Color on, off;
  BeadsPainter(this.n, this.filled, this.on, this.off);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 12;
    for (var i = 0; i < n; i++) {
      final a = -pi / 2 + 2 * pi * i / n;
      final o = c + Offset(cos(a), sin(a)) * r;
      final isOn = i < filled;
      final last = isOn && i == filled - 1;
      canvas.drawCircle(
        o,
        last ? 8.0 : (n > 30 ? 5.0 : 6.0),
        Paint()..color = isOn ? on : off,
      );
    }
  }

  @override
  bool shouldRepaint(BeadsPainter o) =>
      o.n != n || o.filled != filled || o.on != on || o.off != off;
}

class _TextDialog extends StatefulWidget {
  final String title, hint;
  final bool number;
  const _TextDialog(this.title, this.hint, this.number);
  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  final ctl = TextEditingController();

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: ctl,
        autofocus: true,
        maxLength: widget.number ? 6 : 120,
        keyboardType: widget.number ? TextInputType.number : TextInputType.text,
        inputFormatters: widget.number ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(hintText: widget.hint, border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
            onPressed: () => Navigator.pop(context, ctl.text.trim()), child: const Text('حفظ')),
      ],
    );
  }
}

Future<String?> askText(BuildContext c, String title, String hint, {bool number = false}) =>
    showDialog<String>(context: c, builder: (_) => _TextDialog(title, hint, number));

void pickDhikr(BuildContext context, Store s) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
      child: ListenableBuilder(
        listenable: s,
        builder: (_, __) {
          final cs = Theme.of(ctx).colorScheme;
          final items = <Widget>[];
          void group(String title, List<String> list, {bool custom = false}) {
            items.add(Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Text(title,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.bold, color: cs.primary)),
            ));
            for (final d in list) {
              final c = s.counts[d] ?? 0;
              items.add(ListTile(
                selected: d == s.sel,
                leading: Icon(d == s.sel ? Icons.check_circle : Icons.circle_outlined),
                title: Text(d, style: const TextStyle(fontSize: 17, height: 1.6)),
                subtitle: c > 0 ? Text('العدد: $c') : null,
                trailing: custom
                    ? IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => s.removeCustom(d))
                    : null,
                onTap: () {
                  s.set(() => s.sel = d);
                  Navigator.pop(ctx);
                },
              ));
            }
          }

          if (s.custom.isNotEmpty) group('أذكاري', s.custom, custom: true);
          for (final g in groups) {
            group(g.$1, g.$2);
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.add_circle_outline),
                title: const Text('إضافة ذكر جديد'),
                onTap: () async {
                  final v = await askText(ctx, 'ذكر جديد', 'اكتب الذكر');
                  if (v != null) {
                    s.addCustom(v);
                    if (ctx.mounted) Navigator.pop(ctx);
                  }
                },
              ),
              const Divider(height: 1),
              Flexible(child: ListView(shrinkWrap: true, children: items)),
            ],
          );
        },
      ),
    ),
  );
}

void pickTarget(BuildContext context, Store s) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('الهدف في كل جولة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in [10, 33, 99, 100, 500, 1000, 0])
                  ChoiceChip(
                    label: Text(t == 0 ? 'مفتوح' : '$t'),
                    selected: s.target == t,
                    onSelected: (_) {
                      s.set(() => s.target = t);
                      Navigator.pop(ctx);
                    },
                  ),
                ActionChip(
                  label: const Text('مخصص'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final v = await askText(context, 'هدف مخصص', 'اكتب رقمًا', number: true);
                    final n = int.tryParse(v ?? '');
                    if (n != null && n > 0) s.set(() => s.target = n);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

void confirmReset(BuildContext context, Store s) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('تصفير العداد'),
      content: const Text('سيتم تصفير عداد هذا الذكر فقط.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            s.reset();
            Navigator.pop(ctx);
          },
          child: const Text('تصفير'),
        ),
      ],
    ),
  );
}
