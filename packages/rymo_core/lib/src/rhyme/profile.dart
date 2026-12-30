import '../phon/cs_g2p.dart';
import '../phon/phonemes.dart';
import 'keys.dart';

/// Language-specific definition of syllables, keys and rhyme classes.
abstract class RhymeProfile {
  String get id;

  /// Words inside a line.
  RegExp get wordPattern => _letters;
  static final _letters = RegExp(r'[\p{L}]+', unicode: true);

  /// Written form as stored in a pack (lowercase, no punctuation).
  String normalize(String word);

  /// Converts a written word to phonemes.
  String phonemize(String word, {bool beforePause = true});

  bool isNucleus(String phon, int i);

  String fold(String key);

  /// Other phonemes that [fold] maps to [c].
  List<String> unfold(String c);

  /// Null when the word has no nucleus (e.g. prepositions `k s v z`).
  RhymeKeys? keysFor(String phon);

  /// Classifies two line ends given as phoneme strings.
  RhymeLevel classify(String a, String b) =>
      classifyKeys(a, keysFor(a), b, keysFor(b));

  /// Classification with precomputed keys (avoids recomputing in hot loops).
  RhymeLevel classifyKeys(String pa, RhymeKeys? ka, String pb, RhymeKeys? kb);

  /// Assonance counts as a rhyme of its own (Spanish, Portuguese).
  bool get assonanceIsRhyme => false;

  /// How a pack word is written in a verse; German nouns get a capital.
  String display(String form, int? gram) => form;

  /// `gram` code of the tag `NN`.
  static const int _nn = (0x4e << 7) | 0x4e;
  int get nounGram => _nn;

  /// Whether [word] ends in an inflection or derivation, so that a rhyme with
  /// the same ending and tag comes for free and ranks last.
  bool hasGrammaticalEnding(String word, int syllables) => true;

  /// Further `f1` keys that rhyme loosely with [k] beyond its folded family.
  Iterable<String> looseProbes(RhymeKeys k) => const [];

  /// Indexes of nuclei in [phon].
  List<int> nuclei(String phon) => [
    for (var i = 0; i < phon.length; i++)
      if (isNucleus(phon, i)) i,
  ];

  /// Length of the common phoneme suffix ("richness" inside a level).
  static int commonSuffix(String a, String b) {
    var n = 0;
    while (n < a.length &&
        n < b.length &&
        a.codeUnitAt(a.length - 1 - n) == b.codeUnitAt(b.length - 1 - n)) {
      n++;
    }
    return n;
  }
}

/// Czech profile `cs`.
class CzechProfile extends RhymeProfile {
  final CzechG2P g2p;

  CzechProfile({CzechG2P? g2p}) : g2p = g2p ?? const CzechG2P();

  @override
  String get id => 'cs';

  @override
  String phonemize(String word, {bool beforePause = true}) =>
      g2p.toPhonemes(word, beforePause: beforePause);

  @override
  bool isNucleus(String p, int i) {
    final c = p[i];
    if (isCzVowel(c)) return true;
    if (i == 0 || isCzVowel(p[i - 1])) return false;
    final last = i + 1 == p.length;
    if (c == 'r' || c == 'l') return last || !isCzVowel(p[i + 1]);
    if (c == 'm') return last;
    return false;
  }

  @override
  String fold(String key) => foldCz(key);

  @override
  List<String> unfold(String c) => switch (c) {
    'a' => const ['A'],
    'e' => const ['E'],
    'i' => const ['I'],
    'o' => const ['O'],
    'u' => const ['U'],
    _ => const [],
  };

  @override
  String normalize(String word) => CzechG2P.normalize(word);

  @override
  RhymeKeys? keysFor(String p) {
    final n = nuclei(p);
    if (n.isEmpty) return null;
    final last = n.last;
    final open = last == p.length - 1;
    final f1 = (open && last > 0 && !n.contains(last - 1))
        ? p.substring(last - 1)
        : p.substring(last);
    final hasTwo = n.length >= 2;
    return RhymeKeys(
      f1: f1,
      f2: hasTwo ? p.substring(n[n.length - 2]) : null,
      as2: hasTwo ? fold(p[n[n.length - 2]] + p[last]) : null,
      open: open,
      syl: n.length,
    );
  }

  /// Open monosyllables with another onset (dá/má): probe `C + vowel`.
  @override
  Iterable<String> looseProbes(RhymeKeys k) sync* {
    if (!k.open || k.syl != 1 || k.f1.length != 2) return;
    final v = fold(k.f1[1]);
    for (final c in _onsets.split('')) {
      yield c + v;
      for (final u in unfold(v)) {
        yield c + u;
      }
    }
  }

  static const _onsets = 'pbtdTDkgfvszSZxhcC34mnNlrRj';

  @override
  RhymeLevel classifyKeys(String pa, RhymeKeys? ka, String pb, RhymeKeys? kb) {
    if (pa == pb) return RhymeLevel.identical;
    if (ka == null || kb == null) return RhymeLevel.none;
    if (ka.f2 != null && ka.f2 == kb.f2) return RhymeLevel.full;
    if (ka.f1 == kb.f1) {
      if (!ka.open) return RhymeLevel.masc;
      return ka.syl == 1 && kb.syl == 1 ? RhymeLevel.masc : RhymeLevel.weak;
    }
    if (ka.f2 != null && kb.f2 != null && fold(ka.f2!) == fold(kb.f2!)) {
      return RhymeLevel.looseFull;
    }
    if (fold(ka.f1) == fold(kb.f1) && ka.open == kb.open) {
      return RhymeLevel.loose;
    }
    if (_openMonoRhyme(ka, kb)) return RhymeLevel.loose;
    if (ka.as2 != null && ka.as2 == kb.as2) return RhymeLevel.assonance;
    return RhymeLevel.none;
  }

  /// Open monosyllables with the same vowel but a different onset
  /// (dá/má, jsou/svou) count as loose rhymes (owner decision after M0).
  static bool _openMonoRhyme(RhymeKeys ka, RhymeKeys kb) =>
      ka.open &&
      kb.open &&
      ka.syl == 1 &&
      kb.syl == 1 &&
      foldCz(ka.f1[ka.f1.length - 1]) == foldCz(kb.f1[kb.f1.length - 1]);
}
