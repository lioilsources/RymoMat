import 'package:rymo_core/rymo_core.dart';

/// Verse lines a warm-up asks for.
const kWarmupLines = 4;

/// Words offered per day.
const kWarmupWords = 3;

final _token = RegExp(r'\p{L}+', unicode: true);

/// One prompt word with the stems that count as using it.
class WarmupWord {
  final String word;
  final List<String> stems;
  const WarmupWord(this.word, this.stems);

  /// Parses a line `word [stem,stem…]` of `assets/warmup/<lang>.txt`.
  static WarmupWord parse(String line) {
    final parts = line.trim().split(RegExp(r'\s+'));
    if (parts.length > 1) return WarmupWord(parts[0], parts[1].split(','));
    final folded = slugify(parts[0]);
    final stem =
        folded.length > 3 && 'aeiouy'.contains(folded[folded.length - 1])
        ? folded.substring(0, folded.length - 1)
        : folded;
    return WarmupWord(parts[0], [stem]);
  }

  bool usedIn(Iterable<String> foldedTokens) =>
      foldedTokens.any((t) => stems.any(t.startsWith));
}

List<WarmupWord> parseWarmupWords(String source) => [
  for (final l in source.split('\n'))
    if (l.trim().isNotEmpty && !l.startsWith('#')) WarmupWord.parse(l),
];

/// Local calendar day as `YYYY-MM-DD`.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int _dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

/// The three words of [day]: the same on every device, offline. The list is
/// reshuffled once all words were used, so nothing repeats within a round.
List<WarmupWord> warmupFor(DateTime day, List<WarmupWord> words) {
  final perRound = words.length ~/ kWarmupWords;
  if (perRound == 0) return words;
  final n = _dayNumber(day);
  final order = List.of(words);
  // Own generator: dart:math does not promise a stable sequence.
  var seed = (n ~/ perRound) * 7919 + 17;
  for (var i = order.length - 1; i > 0; i--) {
    seed = (seed * 48271) % 0x7fffffff;
    final j = seed % (i + 1);
    final t = order[i];
    order[i] = order[j];
    order[j] = t;
  }
  final at = (n % perRound) * kWarmupWords;
  return order.sublist(at, at + kWarmupWords);
}

/// What a draft fulfils so far.
class WarmupProgress {
  final List<bool> used;
  final int lines;
  final bool rhymed;
  const WarmupProgress(this.used, this.lines, this.rhymed);

  bool get done => lines >= kWarmupLines && rhymed && used.every((u) => u);
}

/// Checks [text] against the task: every word in any form, four verse lines
/// and one rhyme between two different words.
WarmupProgress checkWarmup(
  List<WarmupWord> words,
  String text,
  RhymeProfile? profile,
) {
  final tokens = {
    for (final m in _token.allMatches(text)) slugify(m.group(0)!),
  };
  final lines = text.split('\n').where((l) => l.trim().isNotEmpty).length;
  var rhymed = false;
  if (profile != null && lines > 1) {
    final ends = <int, String>{};
    for (final l in analyzePoem(profile, text).lines) {
      final g = l.group;
      if (g == null) continue;
      if (ends.putIfAbsent(g, () => l.endWord) != l.endWord) rhymed = true;
    }
  }
  return WarmupProgress(
    [for (final w in words) w.usedIn(tokens)],
    lines,
    rhymed,
  );
}

/// Days in a row with a finished warm-up; today may still be open.
int warmupStreak(Set<String> done, DateTime today) {
  var d = DateTime.utc(today.year, today.month, today.day);
  if (!done.contains(dayKey(d))) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (done.contains(dayKey(d))) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}
