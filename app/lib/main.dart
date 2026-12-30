import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ol1n_telemetry/ol1n_telemetry.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'l10n/app_localizations.dart';
import 'liveops.dart';
import 'screens/notebooks_screen.dart';
import 'screens/rhymer_screen.dart';
import 'screens/settings_screen.dart';
import 'telemetry.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(_initServices().catchError((Object _) {}));
  runApp(const ProviderScope(child: RymoMatApp()));
}

/// Rating prompt and anonymous statistics; the app never waits for them.
Future<void> _initServices() async {
  final version = (await PackageInfo.fromPlatform()).version;
  await initTelemetry(version);
  await initLiveOps(version);
}

class RymoMatApp extends StatelessWidget {
  const RymoMatApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF29335C),
        brightness: b,
      ),
      useMaterial3: true,
    );
    return MaterialApp(
      onGenerateTitle: (c) => AppLocalizations.of(c).appTitle,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      navigatorObservers: [TelemetryNavigatorObserver(kScreenRoutes)],
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [NotebooksScreen(), RhymerScreen(), SettingsScreen()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          Telemetry.screen(kTabScreens[i]);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: l.tabNotebooks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.manage_search),
            label: l.tabRhymer,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: l.tabSettings,
          ),
        ],
      ),
    );
  }
}
