// Evaluation of a pack without golden data (`rymo eval <lang>`): how well
// unknown words are estimated, latency and a sample for manual review.
//
//   dart run rymo_core:eval_pack --pack work/en/en.rpack --out docs/eval_en.md
import 'dart:io';
import 'dart:math';

import 'package:rymo_core/rymo_core.dart';

void main(List<String> args) {
  String arg(String k) => args[args.indexOf('--$k') + 1];
  final core = SuggestCore.open(arg('pack'));
  final lang = core.pack.lang;
  final words = core.pack.forms()..sort();
  final rnd = Random(2026);
  final md = StringBuffer('# Evaluace packu `$lang`\n\n')
    ..writeln(
      'Generuje `rymo eval $lang` (`packages/rymo_core/bin/eval_pack.dart`). '
      '${words.length} nabízených slov, '
      '${(File(arg('pack')).lengthSync() / 1e6).toStringAsFixed(1)} MB.\n',
    );
  String pct(int n, int of) => '${(100 * n / of).toStringAsFixed(1)} %';

  // 1. Lexicon languages: hold out words and estimate them from the rest.
  if (isLexiconLanguage(lang)) {
    final all = core.pack.pronunciations();
    final held = <String>{};
    while (held.length < 2000) {
      held.add(words[rnd.nextInt(words.length)]);
    }
    final rest =
        profileFor(lang, {
              for (final e in all.entries)
                if (!held.contains(e.key)) e.key: e.value,
            })
            as LexiconProfile;
    var exact = 0, last = 0, syl = 0;
    final wrong = <String>[];
    for (final w in held) {
      final want = rest.keysFor(all[w]!), got = rest.keysFor(rest.phonemize(w));
      if (want == null || got == null) continue;
      if (want.f2 == got.f2) {
        exact++;
      } else if (wrong.length < 25) {
        wrong.add('$w (${got.f2} místo ${want.f2})');
      }
      if (want.f1 == got.f1) last++;
      if (want.syl == got.syl) syl++;
    }
    md
      ..writeln('## Odhad výslovnosti neznámého slova\n')
      ..writeln(
        '2 000 slov vyřazených z lexikonu, odhad podle psané přípony:\n',
      )
      ..writeln('- celý rým (`f2`): **${pct(exact, held.length)}**')
      ..writeln('- poslední slabika (`f1`): **${pct(last, held.length)}**')
      ..writeln('- počet slabik: **${pct(syl, held.length)}**\n')
      ..writeln('Chyby, výběr: ${wrong.join(', ')}.\n');
  }

  // 2. Latency on random words, second pass (warm cache).
  final sample = [
    for (var i = 0; i < 1000; i++) words[rnd.nextInt(words.length)],
  ];
  for (final w in sample) {
    core.suggest(SuggestQuery(w));
  }
  final us = <int>[];
  var empty = 0;
  for (final w in sample) {
    final sw = Stopwatch()..start();
    final r = core.suggest(SuggestQuery(w));
    us.add(sw.elapsedMicroseconds);
    if (r.isEmpty) empty++;
  }
  us.sort();
  String ms(double q) =>
      (us[(q * (us.length - 1)).floor()] / 1000).toStringAsFixed(2);

  // 3. The most frequent words among random ones, for a human to check.
  final common = [
    for (final w in sample)
      if ((core.pack.word(w)?.freq ?? 0) > 20000) w,
  ].take(20);

  md
    ..writeln('## Latence `suggest` (1 000 náhodných slov)\n')
    ..writeln('p50 ${ms(.5)} ms, p95 ${ms(.95)} ms, max ${ms(1)} ms.')
    ..writeln('Slov bez jediného návrhu: $empty / 1000.\n')
    ..writeln('## Vzorek k ruční kontrole\n');
  for (final w in common) {
    final r = core.suggest(SuggestQuery(w, limit: 8));
    md.writeln('- **$w**: ${r.map((s) => s.word).join(', ')}');
  }
  File(arg('out')).writeAsStringSync(md.toString());
  core.close();
  stdout.writeln('$lang: suggest p95 ${ms(.95)} ms, empty $empty/1000');
}
