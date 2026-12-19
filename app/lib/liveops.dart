import 'package:flutter/foundation.dart';
import 'package:ol1n_liveops/ol1n_liveops.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Core action and happy moment: the user left a poem with at least
/// [kFinishedPoemLines] verse lines that changed during the visit.
const kPoemWritten = 'poem_written';
const kFinishedPoemLines = 4;

/// Numeric App Store id (`apple_id` in StoreMetrics apps.yaml). Not known
/// yet (the app is not in the App Store); until then the settings row is
/// hidden on iOS so it never opens nothing.
const String? kAppStoreId = null;

/// Whether the "Rate the app" settings row can open a store page here.
bool get canOpenStorePage =>
    kAppStoreId != null || defaultTargetPlatform != TargetPlatform.iOS;

/// Rating prompt only (no drops, no notifications). The package decides when
/// the native dialog may show; the app only reports success.
Future<void> initLiveOps() async {
  final info = await PackageInfo.fromPlatform();
  await Ol1nLiveOps.init(
    LiveOpsConfig(
      app: 'rymomat',
      appVersion: info.version,
      appStoreId: kAppStoreId,
      store: PrefsLiveOpsStore(),
    ),
  );
}

class PrefsLiveOpsStore implements LiveOpsStore {
  @override
  Future<String?> read(String key) async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String key, String value) async =>
      (await SharedPreferences.getInstance()).setString(key, value);

  @override
  Future<void> remove(String key) async =>
      (await SharedPreferences.getInstance()).remove(key);
}

/// True when [after] is a finished poem the user worked on in this visit.
bool isPoemWritten(String before, String after) {
  if (before == after) return false;
  final lines = after.split('\n').where((l) => l.trim().isNotEmpty).length;
  return lines >= kFinishedPoemLines;
}

/// Reports the checkpoint when the editor closes. Callbacks are injectable
/// for tests; by default they go to the package.
void reportPoemClosed(
  String before,
  String after, {
  void Function(String)? coreAction,
  void Function(String)? happyMoment,
}) {
  if (!isPoemWritten(before, after)) return;
  (coreAction ?? Ol1nLiveOps.coreAction)(kPoemWritten);
  (happyMoment ?? (m) => Ol1nLiveOps.review.happyMoment(m))(kPoemWritten);
}
