import 'keys.dart';
import 'profile.dart';

/// Marks the vowel a rhyme starts at inside a phoneme string.
const String stressMark = "'";

/// Shared rules of the languages where a rhyme runs from the stressed vowel
/// to the end of the word.
///
/// Keys: `f2` from the stressed vowel on (the perfect rhyme), `f1` from the
/// last vowel on, `as2` the stressed and the last vowel.
abstract class StressProfile extends RhymeProfile {
  /// One character per vowel phoneme.
  String get vowels;

  /// Phonemes that count as the same in a loose rhyme.
  Map<String, String> get folds;

  /// Whether ending [f1] may rhyme although a word does not carry its stress
  /// there (eternity / be, Freiheit / Zeit).
  bool isWeakRhyme(String f1, {required bool aFinal, required bool bFinal}) =>
      false;

  late final Map<String, List<String>> _unfold = () {
    final m = <String, List<String>>{};
    folds.forEach((k, v) => m.putIfAbsent(v, () => []).add(k));
    return m;
  }();

  @override
  bool isNucleus(String p, int i) => vowels.contains(p[i]);

  @override
  String fold(String key) => key.split('').map((c) => folds[c] ?? c).join();

  @override
  List<String> unfold(String c) => _unfold[c] ?? const [];

  @override
  RhymeKeys? keysFor(String p) {
    final n = nuclei(p);
    if (n.isEmpty) return null;
    final mark = p.indexOf(stressMark);
    final start = mark < 0 ? n.last : mark + 1;
    return RhymeKeys(
      f1: p.substring(n.last).replaceAll(stressMark, ''),
      f2: p.substring(start),
      as2: start == n.last ? fold(p[start]) : fold(p[start] + p[n.last]),
      open: n.last == p.length - 1,
      syl: n.length,
    );
  }

  @override
  RhymeLevel classifyKeys(String pa, RhymeKeys? ka, String pb, RhymeKeys? kb) {
    if (ka == null || kb == null) return RhymeLevel.none;
    if (pa == pb) return RhymeLevel.identical;
    final fa = ka.f1 == ka.f2, fb = kb.f1 == kb.f2;
    if (ka.f2 == kb.f2) return fa ? RhymeLevel.masc : RhymeLevel.full;
    if (ka.f1 == kb.f1 && isWeakRhyme(ka.f1, aFinal: fa, bFinal: fb)) {
      return RhymeLevel.weak;
    }
    if (fold(ka.f2!) == fold(kb.f2!)) {
      return fa ? RhymeLevel.loose : RhymeLevel.looseFull;
    }
    if (ka.as2 == kb.as2) return RhymeLevel.assonance;
    return RhymeLevel.none;
  }
}

/// A profile whose pronunciations come from the pack. A missing word borrows
/// the rhyming part of the known word with the longest shared written ending.
abstract class LexiconProfile extends StressProfile {
  /// Written form -> phonemes.
  final Map<String, String> lexicon;

  LexiconProfile(this.lexicon);

  /// Syllables guessed from spelling.
  int writtenSyllables(String word);

  /// Other spellings to look up when [word] is unknown.
  Iterable<String> spellings(String word) => const [];

  /// Known form of [word], or null.
  String? known(String word) {
    if (lexicon.containsKey(word)) return word;
    for (final s in spellings(word)) {
      if (lexicon.containsKey(s)) return s;
    }
    return null;
  }

  @override
  String phonemize(String word, {bool beforePause = true}) {
    final w = normalize(word);
    if (w.isEmpty) return '';
    final k = known(w);
    return k == null ? _estimate(w) : lexicon[k]!;
  }

  late final List<(String, String)> _byEnding = [
    for (final w in lexicon.keys) (_reverse(w), w),
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  String _estimate(String w) {
    final near = _nearest(w);
    if (near == null) return '';
    final k = keysFor(lexicon[near]!);
    if (k == null) return '';
    final tail = k.f2!;
    // Filler syllables keep the syllable count plausible.
    final pads = (writtenSyllables(w) - nuclei(tail).length).clamp(0, 8);
    return '${vowels[0] * pads}$stressMark$tail';
  }

  /// The word sharing the longest ending (at least two letters) with [w];
  /// among equals the one closest in length.
  String? _nearest(String w) {
    final r = _reverse(w);
    var lo = 0, hi = _byEnding.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_byEnding[mid].$1.compareTo(r) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    var best = 1;
    String? out;
    for (var i = lo - 8; i < lo + 8; i++) {
      if (i < 0 || i >= _byEnding.length) continue;
      final (rev, word) = _byEnding[i];
      var n = 0;
      while (n < r.length && n < rev.length && r[n] == rev[n]) {
        n++;
      }
      final closer =
          n == best &&
          out != null &&
          (word.length - w.length).abs() < (out.length - w.length).abs();
      if (n > best || closer) {
        best = n;
        out = word;
      }
    }
    return out;
  }

  static String _reverse(String s) => s.split('').reversed.join();
}
