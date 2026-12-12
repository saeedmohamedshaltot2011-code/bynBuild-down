import 'package:flutter/material.dart';
import 'home.dart' show askText;
import 'notifications.dart';
import 'quran.dart' show ar;
import 'store.dart';

class SettingsPage extends StatelessWidget {
  final Store s;
  const SettingsPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(title: const Text('الإعدادات'), centerTitle: true),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Sec('المؤثرات الصوتية', [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تشغيل الصوت عند التسبيح'),
                  value: s.soundOn,
                  onChanged: (v) => s.set(() => s.soundOn = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('صوت خاص عند اكتمال الجولة'),
                  value: s.doneSound,
                  onChanged: (v) {
                    s.set(() => s.doneSound = v);
                    if (v && s.soundOn) s.sfx.complete(s.volume);
                  },
                ),
                const SizedBox(height: 6),
                const Text('نوع الصوت'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var i = 0; i < Sfx.names.length; i++)
                      ChoiceChip(
                        label: Text(Sfx.names[i]),
                        selected: s.soundType == i,
                        onSelected: (_) {
                          s.set(() => s.soundType = i);
                          s.sfx.tap(i, s.volume);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.volume_down),
                    Expanded(
                      child: Slider(
                        value: s.volume,
                        min: 0.1,
                        max: 1,
                        divisions: 9,
                        label: '${(s.volume * 100).round()}%',
                        onChanged: (v) => s.set(() => s.volume = v),
                        onChangeEnd: (v) => s.sfx.tap(s.soundType, v),
                      ),
                    ),
                    const Icon(Icons.volume_up),
                  ],
                ),
              ]),
              _Sec('الاهتزاز', [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('اهتزاز عند التسبيح'),
                  value: s.haptic,
                  onChanged: (v) => s.set(() => s.haptic = v),
                ),
                if (s.haptic) ...[
                  const Text('قوة الاهتزاز'),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('خفيف')),
                        ButtonSegment(value: 1, label: Text('متوسط')),
                        ButtonSegment(value: 2, label: Text('قوي')),
                      ],
                      selected: {s.hapticLevel},
                      onSelectionChanged: (v) => s.set(() => s.hapticLevel = v.first),
                    ),
                  ),
                ],
              ]),
              _Sec('المظهر', [
                const Text('شكل المسبحة'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('خرز')),
                      ButtonSegment(value: 1, label: Text('حلقة')),
                      ButtonSegment(value: 2, label: Text('رقمي')),
                    ],
                    selected: {s.skin},
                    onSelectionChanged: (v) => s.set(() => s.skin = v.first),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('نمط التطبيق'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 2, label: Text('ملكي')),
                      ButtonSegment(value: 1, label: Text('خشبي')),
                      ButtonSegment(value: 0, label: Text('كلاسيكي')),
                    ],
                    selected: {s.look},
                    onSelectionChanged: (v) => s.set(() {
                      s.look = v.first;
                      s.accent = 0;
                    }),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('الوضع'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('تلقائي')),
                      ButtonSegment(value: 1, label: Text('نهاري')),
                      ButtonSegment(value: 2, label: Text('ليلي')),
                    ],
                    selected: {s.themeMode},
                    onSelectionChanged: (v) => s.set(() => s.themeMode = v.first),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('اللون'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (var i = 0; i < s.accents.length; i++)
                      GestureDetector(
                        onTap: () => s.set(() => s.accent = i),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: s.accents[i],
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: s.accent == i ? cs.onSurface : Colors.transparent,
                                width: 3),
                          ),
                          child: s.accent == i
                              ? const Icon(Icons.check, color: Colors.white, size: 20)
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Text('حجم نص الذكر'),
                    Expanded(
                      child: Slider(
                        value: s.textScale,
                        min: 0.8,
                        max: 1.3,
                        divisions: 5,
                        onChanged: (v) => s.set(() => s.textScale = v),
                      ),
                    ),
                  ],
                ),
              ]),
              _Sec('الورد اليومي', [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('تفعيل الورد اليومي والتذكير'),
                  subtitle: const Text('إشعار يومي إذا لم تُكمل وردك'),
                  value: s.wirdOn,
                  onChanged: (v) async {
                    if (v) await Notifier.requestPermission();
                    s.saveWird(() => s.wirdOn = v);
                  },
                ),
                if (s.wirdOn) ...[
                  const SizedBox(height: 6),
                  const Text('عدد الصفحات يوميًا'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final n in [1, 2, 5, 10, 20, 30, 40])
                        ChoiceChip(
                          label: Text(ar(n)),
                          selected: s.wirdPages == n,
                          onSelected: (_) => s.saveWird(() => s.wirdPages = n),
                        ),
                      ActionChip(
                        label: const Text('مخصص'),
                        onPressed: () async {
                          final v = await askText(context, 'عدد الصفحات يوميًا', 'اكتب رقمًا', number: true);
                          final n = int.tryParse(v ?? '');
                          if (n != null && n > 0 && n <= 604) s.saveWird(() => s.wirdPages = n);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ورد ${ar(s.wirdPages)} صفحة يوميًا = ختمة كل ${ar((604 / s.wirdPages).ceil())} يوم تقريبًا',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.alarm),
                    title: const Text('وقت التذكير'),
                    subtitle: Text(
                        '${ar(s.wirdHour % 12 == 0 ? 12 : s.wirdHour % 12)}:${ar(s.wirdMinute).padLeft(2, '٠')} ${s.wirdHour < 12 ? 'ص' : 'م'}'),
                    onTap: () async {
                      final t = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(hour: s.wirdHour, minute: s.wirdMinute));
                      if (t != null) {
                        s.saveWird(() {
                          s.wirdHour = t.hour;
                          s.wirdMinute = t.minute;
                        });
                      }
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('إشعار تجريبي'),
                    onTap: () async {
                      await Notifier.requestPermission();
                      Notifier.test();
                    },
                  ),
                ],
              ]),
              _Sec('القرآن والتسميع', [
                const Text('طريقة التصفح'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('وجه كامل')),
                      ButtonSegment(value: 0, label: Text('آيات متتابعة')),
                    ],
                    selected: {s.readMode},
                    onSelectionChanged: (v) => s.set(() => s.readMode = v.first),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.readMode == 1
                      ? 'كل وجه من المصحف يملأ الشاشة، وتقلّب بالسحب.'
                      : 'الآيات متتابعة في قائمة تمرّر فيها للأسفل.',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                const Text('درجة الصرامة (للتسميع الصوتي التجريبي)'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('متساهل')),
                      ButtonSegment(value: 1, label: Text('متوسط')),
                      ButtonSegment(value: 2, label: Text('صارم')),
                    ],
                    selected: {s.strict},
                    onSelectionChanged: (v) => s.set(() => s.strict = v.first),
                  ),
                ),
              ]),
              _Sec('المصحف والخط', [
                Row(
                  children: [
                    const Text('حجم خط القرآن'),
                    Expanded(
                      child: Slider(
                        value: s.quranScale,
                        min: 0.8,
                        max: 1.5,
                        divisions: 7,
                        label: '${(s.quranScale * 100).round()}٪',
                        onChanged: (v) => s.set(() => s.quranScale = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text('لون ورق المصحف'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('كريمي')),
                      ButtonSegment(value: 1, label: Text('أبيض')),
                      ButtonSegment(value: 2, label: Text('داكن')),
                    ],
                    selected: {s.mushafPaper},
                    onSelectionChanged: (v) => s.set(() => s.mushafPaper = v.first),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('الإطار المزخرف للصفحة'),
                  value: s.showFrame,
                  onChanged: (v) => s.set(() => s.showFrame = v),
                ),
              ]),
              _Sec('التسميع والاستماع', [
                const Text('طريقة التسميع الافتراضية'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('ذاتي')),
                      ButtonSegment(value: 1, label: Text('بالتلميح')),
                      ButtonSegment(value: 2, label: Text('إكمال')),
                    ],
                    selected: {s.tMode},
                    onSelectionChanged: (v) => s.set(() => s.tMode = v.first),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إظهار أشرطة بعدد كلمات الآية المخفية'),
                  value: s.tBars,
                  onChanged: (v) => s.set(() => s.tBars = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('الانتقال التلقائي بعد التقييم'),
                  value: s.tAuto,
                  onChanged: (v) => s.set(() => s.tAuto = v),
                ),
                const SizedBox(height: 8),
                const Text('تكرار الاستماع للآية'),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('مرة')),
                      ButtonSegment(value: 1, label: Text('٣ مرات')),
                      ButtonSegment(value: 2, label: Text('بلا توقف')),
                    ],
                    selected: {s.aRepeat},
                    onSelectionChanged: (v) => s.set(() => s.aRepeat = v.first),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('سرعة الاستماع'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final r in [0.75, 1.0, 1.25, 1.5])
                      ChoiceChip(
                        label: Text('$r×'),
                        selected: s.aRate == r,
                        onSelected: (_) => s.set(() => s.aRate = r),
                      ),
                  ],
                ),
              ]),
              _Sec('البيانات', [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.settings_backup_restore),
                  title: const Text('استعادة الإعدادات الافتراضية'),
                  onTap: () => showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('استعادة الإعدادات'),
                      content: const Text('ستعود الإعدادات إلى وضعها الافتراضي، وتبقى بياناتك.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                        FilledButton(
                          onPressed: () {
                            s.resetSettings();
                            Navigator.pop(ctx);
                          },
                          child: const Text('استعادة'),
                        ),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: const Text('مسح كل العدّادات'),
                  subtitle: const Text('يصفّر الأعداد والإجمالي ويُبقي أذكارك وإعداداتك'),
                  onTap: () => showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('مسح كل العدّادات'),
                      content: const Text('سيتم تصفير جميع الأعداد. لا يمكن التراجع.'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                        FilledButton(
                          onPressed: () {
                            s.clearData();
                            Navigator.pop(ctx);
                          },
                          child: const Text('مسح'),
                        ),
                      ],
                    ),
                  ),
                ),
              ]),
              _Sec('حول التطبيق', [
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline),
                  title: Text('المسبحة الإلكترونية'),
                  subtitle: Text('الإصدار 1.7.0 • يعمل بدون إنترنت'),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }
}

class _Sec extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Sec(this.title, this.children);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withAlpha(150),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: cs.primary)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}
