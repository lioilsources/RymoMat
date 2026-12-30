import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/providers.dart';
import 'language_store.dart';
import 'pass_access.dart';

final languageStoreProvider = Provider<LanguageStore>(
  (ref) => PlatformLanguageStore(),
);
final passAccessProvider = Provider<PassAccess>((ref) => PlatformPassAccess());

/// Which rhyme languages are open. One language is free: whichever the user
/// starts writing in. Until the first verse is saved they may switch at will.
/// The others open with the one-time purchase or Ol1n Pass.
class LanguageAccess {
  /// The free language once it is settled.
  final String? freeLang;
  final bool owned, pass;
  const LanguageAccess({this.freeLang, this.owned = false, this.pass = false});

  bool get unlocked => owned || pass;
  bool canUse(String lang) => unlocked || freeLang == null || freeLang == lang;

  LanguageAccess copyWith({String? freeLang, bool? owned, bool? pass}) =>
      LanguageAccess(
        freeLang: freeLang ?? this.freeLang,
        owned: owned ?? this.owned,
        pass: pass ?? this.pass,
      );
}

class LanguageAccessNotifier extends AsyncNotifier<LanguageAccess> {
  static const _free = 'freeLang', _owned = 'langsOwned', _pass = 'langsPass';

  @override
  Future<LanguageAccess> build() async {
    final p = await SharedPreferences.getInstance();
    final store = ref.read(languageStoreProvider);
    final sub = store.owned.listen((_) => unawaited(_setOwned()));
    ref.onDispose(sub.cancel);

    var free = p.getString(_free);
    if (free == null) {
      // Verses written before languages were sold settle the free one.
      final list = await (await ref.read(repositoryProvider.future)).list();
      for (final e in list) {
        if (e.notebook.poems.any((x) => x.text.trim().isNotEmpty)) {
          free = _known(e.notebook.lang);
          await p.setString(_free, free);
          break;
        }
      }
    }
    final pass = ref.read(passAccessProvider);
    if (pass.available) unawaited(_startPass(pass));
    return LanguageAccess(
      freeLang: free,
      owned: p.getBool(_owned) ?? false,
      // The last known state, so nothing locks while the SDK starts.
      pass: pass.available && (p.getBool(_pass) ?? false),
    );
  }

  static String _known(String lang) =>
      bundledPacks.containsKey(lang) ? lang : 'cs';

  Future<void> _startPass(PassAccess pass) async {
    void update() => unawaited(_setPass(pass.hasPass.value));
    pass.hasPass.addListener(update);
    ref.onDispose(() => pass.hasPass.removeListener(update));
    try {
      await pass.init();
      await _setPass(pass.hasPass.value);
    } on Exception catch (e) {
      debugPrint('pass: $e');
    }
  }

  Future<void> _setOwned() async {
    final cur = await future;
    if (cur.owned) return;
    state = AsyncData(cur.copyWith(owned: true));
    await (await SharedPreferences.getInstance()).setBool(_owned, true);
  }

  Future<void> _setPass(bool on) async {
    final cur = await future;
    if (cur.pass == on) return;
    state = AsyncData(cur.copyWith(pass: on));
    await (await SharedPreferences.getInstance()).setBool(_pass, on);
  }

  /// Verses in [lang] were saved; the first call settles the free language.
  Future<void> settle(String lang) async {
    final cur = await future;
    if (cur.freeLang != null) return;
    final free = _known(lang);
    state = AsyncData(cur.copyWith(freeLang: free));
    await (await SharedPreferences.getInstance()).setString(_free, free);
  }

  Future<void> restore() async {
    await ref.read(languageStoreProvider).restore();
    final pass = ref.read(passAccessProvider);
    if (pass.available) await pass.restore();
  }
}

final languageAccessProvider =
    AsyncNotifierProvider<LanguageAccessNotifier, LanguageAccess>(
      LanguageAccessNotifier.new,
    );

/// The chosen language, or the free one when the chosen one is locked (Pass
/// ended, purchase refunded).
final activeLangProvider = FutureProvider<String>((ref) async {
  final lang = await ref.watch(rhymeLangProvider.future);
  final access = await ref.watch(languageAccessProvider.future);
  return access.canUse(lang) ? lang : access.freeLang!;
});
