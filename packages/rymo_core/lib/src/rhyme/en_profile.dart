import '../phon/en_phon.dart';
import 'keys.dart';
import 'profile.dart';

/// English profile `en`: pronunciations come from the pack, words missing
/// there are estimated from the longest shared written ending.
///
/// Keys: `f2` from the stressed vowel to the end (the perfect rhyme), `f1`
/// from the last vowel to the end, `as2` the vowels from the stressed one on.
class EnglishProfile extends RhymeProfile {
  /// Written form -> phonemes.
  final Map<String, String> lexicon;

  EnglishProfile(this.lexicon);

  late final List<(String, String)> _byEnding = [
    for (final w in lexicon.keys) (_reverse(w), w),
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  static final _line = RegExp(r"[\p{L}]+(?:['’][\p{L}]+)*", unicode: true);
  static final _strip = RegExp(r"[^\p{L}']", unicode: true);
  static final _vowelLetters = RegExp('[aeiouy]+');

  @override
  String get id => 'en';

  @override
  RegExp get wordPattern => _line;

  @override
  String normalize(String word) {
    var w = word.toLowerCase().replaceAll('’', "'").replaceAll(_strip, '');
    while (w.startsWith("'")) {
      w = w.substring(1);
    }
    while (w.endsWith("'")) {
      w = w.substring(0, w.length - 1);
    }
    return w;
  }

  @override
  String phonemize(String word, {bool beforePause = true}) {
    final w = normalize(word);
    if (w.isEmpty) return '';
    return lexicon[w] ?? _estimate(w);
  }

  @override
  bool isNucleus(String p, int i) => isEnVowel(p[i]);

  /// Slant rhymes: voicing pairs, nasals and the cot/caught vowels fall
  /// together (love/enough, time/fine).
  static const _fold = {
    'b': 'p',
    'd': 't',
    'g': 'k',
    'v': 'f',
    'z': 's',
    'D': 'T',
    'Z': 'S',
    'J': 'C',
    'm': 'n',
    'N': 'n',
    'O': 'a',
  };
  static final Map<String, List<String>> _unfold = () {
    final m = <String, List<String>>{};
    _fold.forEach((k, v) => m.putIfAbsent(v, () => []).add(k));
    return m;
  }();

  @override
  String fold(String key) => key.split('').map((c) => _fold[c] ?? c).join();

  @override
  List<String> unfold(String c) => _unfold[c] ?? const [];

  static final _ending = RegExp(
    r'(?:ing|ings|ed|ly|ness|ion|ions|ity|est|ers?|able|ful|less)$',
  );

  @override
  bool hasGrammaticalEnding(String word, int syllables) =>
      syllables > 1 && _ending.hasMatch(word);

  @override
  RhymeKeys? keysFor(String p) {
    final n = nuclei(p);
    if (n.isEmpty) return null;
    final mark = p.indexOf(enStress);
    final start = mark < 0 ? n.last : mark + 1;
    return RhymeKeys(
      f1: p.substring(n.last).replaceAll(enStress, ''),
      f2: p.substring(start),
      as2: [
        for (final i in n)
          if (i >= start) _fold[p[i]] ?? p[i],
      ].join(),
      open: n.last == p.length - 1,
      syl: n.length,
    );
  }

  @override
  RhymeLevel classifyKeys(String pa, RhymeKeys? ka, String pb, RhymeKeys? kb) {
    if (ka == null || kb == null) return RhymeLevel.none;
    if (pa == pb) return RhymeLevel.identical;
    // The rhyme starts at the last vowel, i.e. the stress is final.
    final fa = ka.f1 == ka.f2, fb = kb.f1 == kb.f2;
    if (ka.f2 == kb.f2) return fa ? RhymeLevel.masc : RhymeLevel.full;
    // Promoted ending: eternity / be. One side must carry the stress there,
    // and a schwa (also before r) never does.
    if (ka.f1 == kb.f1 && fa != fb && !'uR'.contains(ka.f1[0])) {
      return RhymeLevel.weak;
    }
    if (fold(ka.f2!) == fold(kb.f2!)) {
      return fa ? RhymeLevel.loose : RhymeLevel.looseFull;
    }
    if (ka.as2 == kb.as2) return RhymeLevel.assonance;
    return RhymeLevel.none;
  }

  /// Rhyming part of the most similar known word plus filler syllables, so
  /// the syllable count stays plausible.
  String _estimate(String w) {
    final near = _nearest(w);
    if (near == null) return '';
    final phon = lexicon[near]!;
    final k = keysFor(phon);
    if (k == null) return '';
    final tail = k.f2!;
    final tailSyl = nuclei(tail).length;
    final pads = (_syllables(w) - tailSyl).clamp(0, 8);
    return "${'u' * pads}$enStress$tail";
  }

  static int _syllables(String w) {
    final n = _vowelLetters.allMatches(w).length;
    final silent =
        n > 1 && w.endsWith('e') && !w.endsWith('le') && !w.endsWith('ee');
    return silent ? n - 1 : n;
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
    void consider(int i) {
      if (i < 0 || i >= _byEnding.length) return;
      final (rev, word) = _byEnding[i];
      var n = 0;
      while (n < r.length && n < rev.length && r[n] == rev[n]) {
        n++;
      }
      if (n > best ||
          (n == best &&
              out != null &&
              (word.length - w.length).abs() <
                  (out!.length - w.length).abs())) {
        best = n;
        out = word;
      }
    }

    for (var i = lo - 8; i < lo + 8; i++) {
      consider(i);
    }
    return out;
  }

  static String _reverse(String s) => s.split('').reversed.join();
}
