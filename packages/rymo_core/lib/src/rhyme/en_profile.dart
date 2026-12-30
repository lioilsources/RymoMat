import 'stress_profile.dart';

/// English profile `en`; pronunciations come from CMUdict through the pack.
class EnglishProfile extends LexiconProfile {
  EnglishProfile(super.lexicon);

  static final _line = RegExp(r"[\p{L}]+(?:['’][\p{L}]+)*", unicode: true);
  static final _strip = RegExp(r"[^\p{L}']", unicode: true);
  static final _edges = RegExp(r"^'+|'+$");
  static final _vowelLetters = RegExp('[aeiouy]+');

  @override
  String get id => 'en';

  @override
  String get vowels => 'uaAOWYeREiIoQUV';

  @override
  RegExp get wordPattern => _line;

  @override
  String normalize(String word) => word
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll(_strip, '')
      .replaceAll(_edges, '');

  /// Slant rhymes: voicing pairs, nasals and the cot/caught vowels fall
  /// together (love/enough, time/fine).
  @override
  Map<String, String> get folds => const {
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

  /// Promoted ending: one side must carry the stress there, and a schwa
  /// (also before r) never does.
  @override
  bool isWeakRhyme(String f1, {required bool aFinal, required bool bFinal}) =>
      aFinal != bFinal && !'uR'.contains(f1[0]);

  static final _ending = RegExp(
    r'(?:ing|ings|ed|ly|ness|ion|ions|ity|est|ers?|able|ful|less)$',
  );

  @override
  bool hasGrammaticalEnding(String word, int syllables) =>
      syllables > 1 && _ending.hasMatch(word);

  @override
  int writtenSyllables(String w) {
    final n = _vowelLetters.allMatches(w).length;
    final silent =
        n > 1 && w.endsWith('e') && !w.endsWith('le') && !w.endsWith('ee');
    return silent ? n - 1 : n;
  }
}
