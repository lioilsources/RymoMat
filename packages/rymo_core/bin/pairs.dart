// Attested rhyme pairs from an unannotated corpus. A pair counts when
// two line ends of one stanza at most four lines apart rhyme by
// pronunciation, so no external rhyme tagger is needed.
//
//   dart run rymo_core:pairs --lang en --norm work/norm/poetree-en.jsonl \
//     --dir work/en [--phon work/raw/cmudict/cmudict.dict] [--year 2026]
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:rymo_core/rymo_core.dart';

const _window = 4;
const _maxCiteLine = 80;

class _Pair {
  int n = 0;
  final authors = <String>{};
  final cites = <List<String>>[];
}

Future<void> main(List<String> args) async {
  String arg(String k, [String? d]) {
    final i = args.indexOf('--$k');
    if (i >= 0 && i + 1 < args.length) return args[i + 1];
    return d ?? (throw ArgumentError('missing --$k'));
  }

  final year = int.parse(arg('year', '${DateTime.now().year}'));
  final dir = arg('dir');
  final lang = arg('lang');
  final lexical = isLexiconLanguage(lang);
  final profile = profileFor(
    lang,
    lexical ? readPronunciations(lang, arg('phon')).phon : const {},
  );
  // The form a pair is stored under; null when it cannot be in the pack.
  String? form(LineEnd e) =>
      profile is LexiconProfile ? profile.known(e.word) : e.word;
  final pairs = <(String, String), _Pair>{};
  var poems = 0;
  final lines = File(
    arg('norm'),
  ).openRead().transform(utf8.decoder).transform(const LineSplitter());
  await for (final l in lines) {
    if (l.isEmpty) continue;
    poems++;
    final poem = jsonDecode(l) as Map<String, dynamic>;
    final author = poem['author'] as String;
    final death = poem['death_year'] as int? ?? 0;
    final citable = death > 0 && death + 70 < year;
    final seen = <(String, String)>{};
    for (final st in poem['stanzas'] as List) {
      final verses = (st as List).cast<String>();
      final ends = [for (final v in verses) lineEndOf(profile, v)];
      for (var i = 0; i < ends.length; i++) {
        for (var j = i + 1; j < ends.length && j - i <= _window; j++) {
          final a = ends[i], b = ends[j];
          final wa = form(a), wb = form(b);
          if (wa == null || wb == null || wa == wb) continue;
          final level = profile.classifyKeys(a.phon, a.keys, b.phon, b.keys);
          if (level == RhymeLevel.identical ||
              !level.atLeast(RhymeLevel.weak)) {
            continue;
          }
          final swap = wa.compareTo(wb) > 0;
          final key = swap ? (wb, wa) : (wa, wb);
          if (seen.add(key)) {
            final e = pairs.putIfAbsent(key, _Pair.new);
            e.n++;
            e.authors.add(author);
            final (la, lb) = swap
                ? (verses[j], verses[i])
                : (verses[i], verses[j]);
            if (citable &&
                la.length <= _maxCiteLine &&
                lb.length <= _maxCiteLine &&
                e.cites.length < 4 &&
                e.cites.every((c) => c[4] != author)) {
              final y = poem['year'] as int? ?? 0;
              e.cites.add([
                key.$1,
                key.$2,
                la,
                lb,
                author,
                poem['work'] as String,
                y > 0 ? '$y' : '',
              ]);
            }
          }
          // The nearest rhyming line is the partner.
          break;
        }
      }
    }
  }
  String clean(String s) => s.replaceAll(RegExp(r'[\t\r\n]+'), ' ').trim();
  final keys = pairs.keys.toList()
    ..sort((x, y) {
      final c = pairs[y]!.n - pairs[x]!.n;
      if (c != 0) return c;
      return x.$1 != y.$1 ? x.$1.compareTo(y.$1) : x.$2.compareTo(y.$2);
    });
  final outP = File(p.join(dir, 'pairs.tsv')).openWrite()
    ..writeln('a\tb\tn\tauthors');
  final outC = File(p.join(dir, 'cites.tsv')).openWrite()
    ..writeln('a\tb\tline_a\tline_b\tauthor\twork\tyear');
  var cites = 0;
  for (final k in keys) {
    final e = pairs[k]!;
    outP.writeln('${k.$1}\t${k.$2}\t${e.n}\t${e.authors.length}');
    for (final c in e.cites) {
      outC.writeln(c.map(clean).join('\t'));
      cites++;
    }
  }
  await outP.close();
  await outC.close();
  stdout.writeln(
    jsonEncode({'poems': poems, 'pairs': keys.length, 'cites': cites}),
  );
}
