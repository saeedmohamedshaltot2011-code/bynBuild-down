import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account.dart';
import 'notifications.dart';
import 'shell.dart';
import 'wood.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final store = Store(prefs);
  store.onWirdChanged = () => Notifier.schedule(store);
  Notifier.schedule(store);
  Notifier.schedulePrayers(store);
  runApp(App(store));
}

class App extends StatelessWidget {
  final Store s;
  const App(this.s, {super.key});

  ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    final wood = s.look == 1;
    final royal = s.look == 2;
    final acc = s.accents[s.accent];
    final base = ColorScheme.fromSeed(seedColor: acc, brightness: b);
    final ColorScheme cs;
    if (wood) {
      cs = base.copyWith(
        primary: dark ? const Color(0xFFD9B084) : acc,
        onPrimary: dark ? const Color(0xFF2B1B0E) : const Color(0xFFFFF6E6),
        primaryContainer: dark ? const Color(0xFF4A3524) : const Color(0xFFE6CDA8),
        onPrimaryContainer: dark ? const Color(0xFFF3E2C8) : const Color(0xFF3A2410),
        secondaryContainer: dark ? const Color(0xFF3F3122) : const Color(0xFFEAD9BC),
        onSecondaryContainer: dark ? const Color(0xFFEBDCC4) : const Color(0xFF3B2B1A),
        tertiary: dark ? const Color(0xFFE0BE7A) : const Color(0xFFA77A2C),
        onTertiary: dark ? const Color(0xFF3A2A06) : Colors.white,
        surface: dark ? const Color(0xFF1F1610) : const Color(0xFFEBDCC3),
        onSurface: dark ? const Color(0xFFEFE2CE) : const Color(0xFF2E2117),
        onSurfaceVariant: dark ? const Color(0xFFC9B79C) : const Color(0xFF5E4A38),
        surfaceContainerLow: dark ? const Color(0xFF271C14) : const Color(0xFFEFE2CB),
        surfaceContainer: dark ? const Color(0xFF2B2018) : const Color(0xFFE2CFB0),
        surfaceContainerHigh: dark ? const Color(0xFF3A2C20) : const Color(0xFFF2E6D0),
        surfaceContainerHighest: dark ? const Color(0xFF34271C) : const Color(0xFFF6ECDA),
        outline: dark ? const Color(0xFF8C7556) : const Color(0xFF8A7050),
        outlineVariant: dark ? const Color(0xFF5E4932) : const Color(0xFFC7AF8A),
      );
    } else if (royal) {
      cs = base.copyWith(
        primary: dark ? const Color(0xFF4FD0AE) : acc,
        onPrimary: dark ? const Color(0xFF00382D) : const Color(0xFFFFF8E7),
        primaryContainer: dark ? const Color(0xFF123B35) : const Color(0xFFD3EBE0),
        onPrimaryContainer: dark ? const Color(0xFFD8F2E8) : const Color(0xFF08342D),
        secondaryContainer: dark ? const Color(0xFF1B3136) : const Color(0xFFE9E1C8),
        onSecondaryContainer: dark ? const Color(0xFFE6EFEA) : const Color(0xFF2B2A1B),
        tertiary: dark ? const Color(0xFFE8C95E) : const Color(0xFFB8921F),
        onTertiary: dark ? const Color(0xFF3A2D00) : Colors.white,
        surface: dark ? const Color(0xFF08181B) : const Color(0xFFF6F1E3),
        onSurface: dark ? const Color(0xFFE8EFEA) : const Color(0xFF13211E),
        onSurfaceVariant: dark ? const Color(0xFFA9BDB6) : const Color(0xFF4A5C56),
        surfaceContainerLow: dark ? const Color(0xFF0D2125) : const Color(0xFFF3EDDC),
        surfaceContainer: dark ? const Color(0xFF11292D) : const Color(0xFFECE5D0),
        surfaceContainerHigh: dark ? const Color(0xFF173338) : const Color(0xFFF9F4E6),
        surfaceContainerHighest: dark ? const Color(0xFF1C3C42) : const Color(0xFFFFFBF0),
        outline: dark ? const Color(0xFF6C8A84) : const Color(0xFF7B8B85),
        outlineVariant: dark ? const Color(0xFF2E4A4E) : const Color(0xFFCFC6AA),
      );
    } else {
      cs = base.copyWith(
        surface: dark ? const Color(0xFF0F1617) : const Color(0xFFFBF7EE),
        surfaceContainerHighest: dark ? const Color(0xFF1D2828) : const Color(0xFFF0E8D6),
        surfaceContainer: dark ? const Color(0xFF172122) : const Color(0xFFF6EFDF),
        tertiary: dark ? const Color(0xFFE2C275) : const Color(0xFFB58A2A),
        onTertiary: dark ? const Color(0xFF3A2C00) : Colors.white,
      );
    }
    final dressed = wood || royal;
    final bar = wood
        ? (dark ? const Color(0xFF2B1D12) : Color.alphaBlend(Colors.black.withAlpha(60), acc))
        : (royal
            ? (dark ? const Color(0xFF0A2A2E) : Color.alphaBlend(Colors.black.withAlpha(45), acc))
            : cs.surface);
    const cream = Color(0xFFF6E9D2);
    final fg = dressed ? cream : cs.onSurface;
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      scaffoldBackgroundColor: cs.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: bar,
        foregroundColor: fg,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: (dressed || dark) ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      navigationBarTheme: dressed
          ? NavigationBarThemeData(
              backgroundColor: bar,
              surfaceTintColor: Colors.transparent,
              indicatorColor: cs.tertiary.withAlpha(110),
              iconTheme: const WidgetStatePropertyAll(IconThemeData(color: cream)),
              labelTextStyle: const WidgetStatePropertyAll(
                  TextStyle(color: cream, fontSize: 11, fontWeight: FontWeight.w600)),
            )
          : NavigationBarThemeData(
              backgroundColor: cs.surfaceContainer,
              surfaceTintColor: Colors.transparent,
              indicatorColor: cs.primaryContainer,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: s,
      builder: (_, __) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'المسبحة',
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        themeMode: [ThemeMode.system, ThemeMode.light, ThemeMode.dark][s.themeMode],
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        builder: (context, child) {
          final c = child ?? const SizedBox.shrink();
          if (s.look == 1) return WoodOverlay(child: c);
          if (s.look == 2) return PatternOverlay(child: c);
          return c;
        },
        home: s.entered ? Shell(s) : LoginPage(s),
      ),
    );
  }
}
