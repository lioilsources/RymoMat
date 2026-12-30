import '../phon/es_g2p.dart';
import '../phon/pt_g2p.dart';
import 'stress_profile.dart';

/// Spanish profile `es`; pronunciation is computed by rules. Assonance is a
/// rhyme of its own right in Spanish verse, so it is always offered.
class SpanishProfile extends StressProfile {
  static const _g2p = SpanishG2P();

  @override
  String get id => 'es';

  @override
  String get vowels => 'aeiou';

  @override
  bool get assonanceIsRhyme => true;

  @override
  String normalize(String word) => SpanishG2P.normalize(word);

  @override
  String phonemize(String word, {bool beforePause = true}) =>
      _g2p.toPhonemes(word);

  /// Most speakers do not tell z from s; r and rr differ only in length.
  @override
  Map<String, String> get folds => const {'T': 's', 'R': 'r'};

  static final _ending = RegExp(
    r'(?:ar|er|ir|ado|ada|ados|adas|ido|ida|idos|idas|ando|iendo|aba|ía|ían|mente|ción|ciones|dad|dades)$',
  );

  @override
  bool hasGrammaticalEnding(String word, int syllables) =>
      syllables > 1 && _ending.hasMatch(word);
}

/// Portuguese profile `pt` (Brazilian pronunciation), computed by rules.
class PortugueseProfile extends StressProfile {
  static const _g2p = PortugueseG2P();

  @override
  String get id => 'pt';

  @override
  String get vowels => 'aeEioOu';

  @override
  bool get assonanceIsRhyme => true;

  @override
  String normalize(String word) => PortugueseG2P.normalize(word);

  @override
  String phonemize(String word, {bool beforePause = true}) =>
      _g2p.toPhonemes(word);

  /// Open and closed e, o rhyme by tradition; spelling often hides which.
  @override
  Map<String, String> get folds => const {'E': 'e', 'O': 'o'};

  static final _ending = RegExp(
    r'(?:ar|er|ir|ado|ada|ados|adas|ido|ida|idos|idas|ando|endo|indo|ava|ia|iam|mente|ção|ções|dade|dades)$',
  );

  @override
  bool hasGrammaticalEnding(String word, int syllables) =>
      syllables > 1 && _ending.hasMatch(word);
}
