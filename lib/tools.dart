import 'dart:math';
import 'package:flutter/material.dart';
import 'memory_page.dart';
import 'quran.dart' show ar, norm;
import 'quran_pages.dart' show openPage;
import 'store.dart';
import 'tools_misc.dart';
import 'tools_quran.dart';
import 'tools_worship.dart';

class ToolDef {
  final String title;
  final IconData icon;
  final Widget Function(BuildContext, Store)? build;
  final void Function(BuildContext, Store)? action;
  const ToolDef(this.title, this.icon, {this.build, this.action});
}

class ToolGroup {
  final String title;
  final List<ToolDef> tools;
  const ToolGroup(this.title, this.tools);
}

final List<ToolGroup> toolGroups = [
  ToolGroup('العبادات والمواقيت', [
    ToolDef('أوقات الصلاة', Icons.schedule, build: (c, s) => PrayerTimesPage(s)),
    ToolDef('اتجاه القبلة', Icons.explore, build: (c, s) => QiblaPage(s)),
    ToolDef('الإمساكية الشهرية', Icons.table_chart, build: (c, s) => ImsakiaPage(s)),
    ToolDef('عدّاد الإفطار والسحور', Icons.hourglass_bottom, build: (c, s) => IftarPage(s)),
    ToolDef('وقت قيام الليل', Icons.nights_stay, build: (c, s) => QiyamPage(s)),
    ToolDef('متتبّع الصلوات', Icons.checklist, build: (c, s) => PrayerTrackerPage(s)),
    ToolDef('متتبّع الصيام', Icons.no_food, build: (c, s) => FastingPage(s)),
    ToolDef('حاسبة الزكاة', Icons.calculate, build: (c, s) => ZakatPage(s)),
  ]),
  ToolGroup('التقويم', [
    ToolDef('التقويم الهجري', Icons.calendar_month, build: (c, s) => HijriCalendarPage(s)),
    ToolDef('محوّل التاريخ', Icons.swap_horiz, build: (c, s) => ConverterPage(s)),
    ToolDef('المناسبات الإسلامية', Icons.celebration, build: (c, s) => OccasionsPage(s)),
  ]),
  ToolGroup('القرآن الكريم', [
    ToolDef('البحث في القرآن', Icons.search, build: (c, s) => QuranSearchPage(s)),
    ToolDef('آية اليوم', Icons.wb_sunny, build: (c, s) => AyahOfDayPage(s)),
    ToolDef('صفحة عشوائية', Icons.shuffle, action: (c, s) => openPage(c, s, Random().nextInt(604) + 1)),
    ToolDef('العلامات المرجعية', Icons.bookmark, build: (c, s) => BookmarksPage(s)),
    ToolDef('مخطط الختمة', Icons.flag, build: (c, s) => KhatmaPage(s)),
    ToolDef('أسماء الله الحسنى', Icons.auto_awesome, build: (c, s) => const NamesPage()),
    ToolDef('إحصائيات القرآن', Icons.bar_chart, build: (c, s) => const QuranStatsPage()),
    ToolDef('سجل الحفظ', Icons.insights, build: (c, s) => MemoryPage(s)),
  ]),
  ToolGroup('اختبر نفسك', [
    ToolDef('خمّن السورة', Icons.quiz, build: (c, s) => QuizPage(s, 0)),
    ToolDef('أكمل الآية', Icons.edit_note, build: (c, s) => QuizPage(s, 1)),
    ToolDef('عدد آيات السورة', Icons.help_outline, build: (c, s) => QuizPage(s, 2)),
  ]),
  ToolGroup('أدواتي', [
    ToolDef('عدّادات مخصّصة', Icons.plus_one, build: (c, s) => CountersPage(s)),
    ToolDef('عادات يومية', Icons.repeat, build: (c, s) => HabitsPage(s)),
    ToolDef('الإنجازات', Icons.emoji_events, build: (c, s) => AchievementsPage(s)),
    ToolDef('إحصائيات التسبيح', Icons.pie_chart, build: (c, s) => TasbihStatsPage(s)),
    ToolDef('تذكيرات الأذكار', Icons.notifications_active, build: (c, s) => RemindersPage(s)),
    ToolDef('الملاحظات', Icons.sticky_note_2, build: (c, s) => NotesPage(s)),
    ToolDef('المؤقّت', Icons.timer, build: (c, s) => TimerPage(s)),
    ToolDef('أدوات الأرقام والنص', Icons.translate, build: (c, s) => const TextToolPage()),
  ]),
];

int get toolsCount {
  var n = 0;
  for (final g in toolGroups) {
    n += g.tools.length;
  }
  return n;
}

class ToolsPage extends StatefulWidget {
  final Store s;
  const ToolsPage(this.s, {super.key});
  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  String q = '';

  void _open(ToolDef t) {
    if (t.action != null) {
      t.action!(context, widget.s);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (c) => t.build!(c, widget.s)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final nq = norm(q);
    return Scaffold(
      appBar: AppBar(title: Text('الأدوات (${ar(toolsCount)})')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: InputDecoration(
              hintText: 'ابحث عن أداة',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: cs.surfaceContainerHighest.withAlpha(190),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
            ),
          ),
          for (final g in toolGroups)
            Builder(builder: (context) {
              final list = g.tools.where((t) => nq.isEmpty || norm(t.title).contains(nq)).toList();
              if (list.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                    child: Text(g.title,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: cs.primary)),
                  ),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.95,
                    children: [
                      for (final t in list)
                        Material(
                          color: cs.surfaceContainerHighest.withAlpha(215),
                          borderRadius: BorderRadius.circular(20),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _open(t),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: cs.tertiary.withAlpha(90)),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                        color: cs.primaryContainer, shape: BoxShape.circle),
                                    child: Icon(t.icon, color: cs.onPrimaryContainer, size: 24),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(t.title,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.3)),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }
}
