import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:rymo_core/rymo_core.dart';
import 'package:rymo_editor/rymo_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../packs/pack_installer.dart';
import '../purchase/language_access.dart';
import '../storage/notebook_repository.dart';

/// Bundled packs by language; `run/rymo release <lang>` produces the zips.
const bundledPacks = {
  'cs': 'assets/packs/cs-v1.zip',
  'en': 'assets/packs/en-v1.zip',
  'de': 'assets/packs/de-v1.zip',
  'es': 'assets/packs/es-v1.zip',
  'pt': 'assets/packs/pt-v1.zip',
};

/// Language to start with: the first device language with a pack, Czech for
/// Slovak, else English.
String defaultRhymeLang(Iterable<Locale> device) {
  for (final l in device) {
    final code = l.languageCode == 'sk' ? 'cs' : l.languageCode;
    if (bundledPacks.containsKey(code)) return code;
  }
  return 'en';
}

/// Language of the rhymer, the warm-up and new notebooks. An existing
/// notebook keeps its own.
class RhymeLangNotifier extends AsyncNotifier<String> {
  static const _key = 'rhymeLang';

  @override
  Future<String> build() async {
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    if (bundledPacks.containsKey(saved)) return saved!;
    // Whoever wrote before languages existed wrote in Czech.
    final repo = await ref.read(repositoryProvider.future);
    if (repo.dir.existsSync()) return 'cs';
    return defaultRhymeLang(WidgetsBinding.instance.platformDispatcher.locales);
  }

  Future<void> set(String lang) async {
    state = AsyncData(lang);
    await (await SharedPreferences.getInstance()).setString(_key, lang);
  }
}

final rhymeLangProvider = AsyncNotifierProvider<RhymeLangNotifier, String>(
  RhymeLangNotifier.new,
);

final installedPackProvider = FutureProvider.family<InstalledPack, String>((
  ref,
  lang,
) async {
  final support = await getApplicationSupportDirectory();
  return PackInstaller(support).ensureBundled(bundledPacks[lang]!);
});

/// The rhyme engine of a language on its long-lived isolate.
final engineProvider = FutureProvider.family<RhymeEngine, String>((
  ref,
  lang,
) async {
  final pack = await ref.watch(installedPackProvider(lang).future);
  final engine = await RhymeEngine.open(pack.path);
  ref.onDispose(engine.close);
  return engine;
});

final rhymeSourceProvider = FutureProvider.family<RhymeSource, String>(
  (ref, lang) async =>
      EngineRhymeSource(await ref.watch(engineProvider(lang).future)),
);

/// Source of the current language (rhymer).
final currentSourceProvider = FutureProvider<RhymeSource>(
  (ref) async => ref.watch(
    rhymeSourceProvider(await ref.watch(activeLangProvider.future)).future,
  ),
);

final repositoryProvider = FutureProvider<NotebookRepository>(
  (ref) async => NotebookRepository(await getApplicationDocumentsDirectory()),
);

class NotebooksNotifier extends AsyncNotifier<List<NotebookEntry>> {
  Future<NotebookRepository> get _repo => ref.read(repositoryProvider.future);

  @override
  Future<List<NotebookEntry>> build() async =>
      (await ref.watch(repositoryProvider.future)).list();

  /// Current notebook by slug (usable without a widget ref).
  Notebook? notebook(String slug) =>
      state.value?.where((e) => e.slug == slug).firstOrNull?.notebook;

  Future<NotebookEntry> create(
    String title, {
    List<NotebookPoem> poems = const [],
  }) async {
    final lang = await ref.read(activeLangProvider.future);
    final e = await (await _repo).create(
      Notebook(title: title, lang: lang, poems: poems),
    );
    ref.invalidateSelf();
    return e;
  }

  Future<void> save(String slug, Notebook nb) async {
    await (await _repo).save(slug, nb);
    if (nb.poems.any((x) => x.text.trim().isNotEmpty)) {
      await ref.read(languageAccessProvider.notifier).settle(nb.lang);
    }
    final list = state.value;
    if (list != null) {
      state = AsyncData([
        for (final e in list) e.slug == slug ? NotebookEntry(slug, nb) : e,
      ]);
    }
  }

  Future<void> delete(String slug) async {
    await (await _repo).delete(slug);
    ref.invalidateSelf();
  }

  Future<NotebookEntry> import(String fileName, String content) async {
    final e = await (await _repo).import(fileName, content);
    ref.invalidateSelf();
    return e;
  }
}

final notebooksProvider =
    AsyncNotifierProvider<NotebooksNotifier, List<NotebookEntry>>(
      NotebooksNotifier.new,
    );

/// Writing preferences (plan §9.1): both off by default.
class WritingSettings {
  final bool capitalizeLines;
  final bool autocorrect;
  const WritingSettings({
    this.capitalizeLines = false,
    this.autocorrect = false,
  });
}

class SettingsNotifier extends AsyncNotifier<WritingSettings> {
  static const _cap = 'capitalizeLines', _auto = 'autocorrect';

  @override
  Future<WritingSettings> build() async {
    final p = await SharedPreferences.getInstance();
    return WritingSettings(
      capitalizeLines: p.getBool(_cap) ?? false,
      autocorrect: p.getBool(_auto) ?? false,
    );
  }

  Future<void> set({bool? capitalizeLines, bool? autocorrect}) async {
    final p = await SharedPreferences.getInstance();
    final cur = state.value ?? const WritingSettings();
    final next = WritingSettings(
      capitalizeLines: capitalizeLines ?? cur.capitalizeLines,
      autocorrect: autocorrect ?? cur.autocorrect,
    );
    await p.setBool(_cap, next.capitalizeLines);
    await p.setBool(_auto, next.autocorrect);
    state = AsyncData(next);
  }
}

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, WritingSettings>(
      SettingsNotifier.new,
    );

/// Temporary directory for shared exports.
Future<Directory> exportDir() async {
  final d = Directory('${(await getTemporaryDirectory()).path}/export');
  d.createSync(recursive: true);
  return d;
}
