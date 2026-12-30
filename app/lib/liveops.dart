import 'package:ol1n_liveops/ol1n_liveops.dart';
import 'package:ol1n_telemetry/ol1n_telemetry.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Core action and happy moment: the user left a poem with at least
/// [kFinishedPoemLines] verse lines that changed during the visit.
const kPoemWritten = 'poem_written';
const kFinishedPoemLines = 4;

/// Numeric App Store id (`apple_id` in StoreMetrics apps.yaml); the settings
/// row opens the App Store page with it on iOS.
const kAppStoreId = '6838902013';

/// Rating prompt only (no drops, no notifications). The package decides when
/// the native dialog may show; the app only reports success.
Future<void> initLiveOps(String appVersion) async {
  await Ol1nLiveOps.init(
    LiveOpsConfig(
      app: 'rymomat',
      appVersion: appVersion,
      appStoreId: kAppStoreId,
      store: PrefsStore(),
      meter: Telemetry.track,
    ),
  );
}

/// SharedPreferences behind both packages; their keys carry own prefixes.
class PrefsStore implements LiveOpsStore, TelemetryStore {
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
  Telemetry.activation();
  (coreAction ?? Ol1nLiveOps.coreAction)(kPoemWritten);
  (happyMoment ?? (m) => Ol1nLiveOps.review.happyMoment(m))(kPoemWritten);
}
