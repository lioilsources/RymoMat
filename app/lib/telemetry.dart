import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:ol1n_telemetry/ol1n_telemetry.dart';
import 'package:path_provider/path_provider.dart';

import 'l10n/app_localizations.dart';
import 'liveops.dart';

/// Route name → screen. The tabs live on `/` and are reported by hand.
const kScreenRoutes = {
  '/': 'notebooks',
  '/notebook': 'notebook',
  '/editor': 'editor',
  '/warmup': 'warmup',
};

/// Tabs of the home shell in their order.
const kTabScreens = ['notebooks', 'rhymer', 'settings'];

/// The one event dictionary of the app, mirrored in `docs/telemetry.md`.
/// The version is read at runtime: the release workflow sets it from the tag.
TelemetryDictionary telemetryDictionary(String appVersion) =>
    TelemetryDictionary(
      appVersion: appVersion,
      languages: {
        for (final l in AppLocalizations.supportedLocales) telemetryLocaleId(l),
      },
      screens: {...kScreenRoutes.values, ...kTabScreens},
      features: const {'rhymer_search', 'import', 'share'},
      lockedTargets: const {'language'},
      events: {
        'warmup_start': const {},
        'warmup_done': const {},
        ...TelemetryDictionary.liveOps(
          coreActions: const {kPoemWritten},
          moments: const {kPoemWritten},
        ),
      },
    );

/// Silent without `TELEMETRY_KEY` and `TELEMETRY_HOST` (release CI only).
Future<void> initTelemetry(String appVersion) => Telemetry.init(
  app: 'rymomat',
  appVersion: appVersion,
  dictionary: telemetryDictionary(appVersion),
  store: PrefsStore(),
  lang: () => telemetryLocaleId(
    basicLocaleListResolution(
      WidgetsBinding.instance.platformDispatcher.locales,
      AppLocalizations.supportedLocales,
    ),
  ),
  hadDataBefore: () async => Directory(
    '${(await getApplicationDocumentsDirectory()).path}/notebooks',
  ).existsSync(),
);
