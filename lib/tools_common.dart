import 'dart:convert';
import 'package:flutter/material.dart';
import 'store.dart';

String two(int n) => n.toString().padLeft(2, '0');
String dkey(DateTime d) => '${d.year}-${d.month}-${d.day}';

Widget panel(BuildContext c, Widget child, {EdgeInsets padding = const EdgeInsets.all(16)}) {
  final cs = Theme.of(c).colorScheme;
  return Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: padding,
    decoration: BoxDecoration(
      color: cs.surfaceContainerHighest.withAlpha(215),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: cs.tertiary.withAlpha(110)),
    ),
    child: child,
  );
}

Widget sectionTitle(BuildContext c, String t) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(t,
          style: TextStyle(
              fontSize: 15, fontWeight: FontWeight.bold, color: Theme.of(c).colorScheme.primary)),
    );

List<String> getList(Store s, String k) => s.p.getStringList(k) ?? <String>[];

Map<String, dynamic> getMap(Store s, String k) {
  final raw = s.p.getString(k);
  if (raw == null) return {};
  try {
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  } catch (_) {
    return {};
  }
}

Future<void> setMap(Store s, String k, Map<String, dynamic> m) => s.p.setString(k, jsonEncode(m));

List<dynamic> getJsonList(Store s, String k) {
  final raw = s.p.getString(k);
  if (raw == null) return [];
  try {
    return List<dynamic>.from(jsonDecode(raw) as List);
  } catch (_) {
    return [];
  }
}

Future<void> setJsonList(Store s, String k, List<dynamic> l) => s.p.setString(k, jsonEncode(l));

double? parseNum(String t) {
  const digits = {
    '٠': '0', '١': '1', '٢': '2', '٣': '3', '٤': '4',
    '٥': '5', '٦': '6', '٧': '7', '٨': '8', '٩': '9', '٫': '.', '٬': '', ',': '',
  };
  final b = StringBuffer();
  for (final ch in t.trim().split('')) {
    b.write(digits[ch] ?? ch);
  }
  return double.tryParse(b.toString());
}

class BigText extends StatelessWidget {
  final String text;
  final double size;
  const BigText(this.text, {this.size = 40, super.key});
  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: size, fontWeight: FontWeight.bold, letterSpacing: 1));
}
