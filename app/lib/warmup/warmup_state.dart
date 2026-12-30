import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rymo_core/rymo_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/providers.dart';
import 'warmup.dart';

final warmupWordsProvider = FutureProvider<List<WarmupWord>>(
  (ref) async =>
      parseWarmupWords(await rootBundle.loadString('assets/warmup/cs.txt')),
);

/// Finished days (`YYYY-MM-DD`), kept only on the device.
class WarmupDaysNotifier extends AsyncNotifier<Set<String>> {
  static const _key = 'warmupDone';

  @override
  Future<Set<String>> build() async =>
      ((await SharedPreferences.getInstance()).getStringList(_key) ?? const [])
          .toSet();

  Future<void> markDone(DateTime day) async {
    final cur = await future;
    final key = dayKey(day);
    if (cur.contains(key)) return;
    final next = {...cur, key};
    state = AsyncData(next);
    await (await SharedPreferences.getInstance()).setStringList(
      _key,
      next.toList()..sort(),
    );
  }
}

final warmupDaysProvider =
    AsyncNotifierProvider<WarmupDaysNotifier, Set<String>>(
      WarmupDaysNotifier.new,
    );

/// Finds or creates today's poem in the warm-up notebook and returns where it
/// is. Older warm-ups that stayed empty are dropped on the way.
Future<({String slug, int index})> openWarmupPoem(
  NotebooksNotifier notebooks, {
  required DateTime day,
  required String notebookTitle,
  required String poemTitle,
}) async {
  const slugKey = 'warmupNotebook', poemKey = 'warmupPoem';
  final p = await SharedPreferences.getInstance();
  final slug = p.getString(slugKey);
  final nb = slug == null ? null : notebooks.notebook(slug);
  if (slug == null || nb == null) {
    // Created with the poem inside: the list reloads from disk right away.
    final e = await notebooks.create(
      notebookTitle,
      poems: [NotebookPoem(title: poemTitle)],
    );
    await p.setString(slugKey, e.slug);
    await p.setStringList(poemKey, [dayKey(day), poemTitle]);
    return (slug: e.slug, index: 0);
  }
  final known = p.getStringList(poemKey);
  final title = known != null && known.length == 2 && known[0] == dayKey(day)
      ? known[1]
      : poemTitle;
  final found = nb.poems.indexWhere((x) => x.title == title);
  if (found >= 0) return (slug: slug, index: found);
  final poems = [
    ...nb.poems.where((x) => x.text.trim().isNotEmpty),
    NotebookPoem(title: poemTitle),
  ];
  await notebooks.save(slug, nb.copyWith(poems: poems));
  await p.setStringList(poemKey, [dayKey(day), poemTitle]);
  return (slug: slug, index: poems.length - 1);
}
