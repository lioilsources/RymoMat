import '../phon/de_phon.dart';
import 'stress_profile.dart';

/// German profile `de`; pronunciations come from ipa-dict through the pack.
class GermanProfile extends LexiconProfile {
  GermanProfile(super.lexicon);

  static final _strip = RegExp(r'[^\p{L}]', unicode: true);
  static final _vowelLetters = RegExp('[aeiouyäöü]+');

  @override
  String get id => 'de';

  @override
  String get vowels => deVowels;

  @override
  String normalize(String word) => word.toLowerCase().replaceAll(_strip, '');

  /// Impure rhymes of the tradition (Blick/Glück, Höhe/Nähe, Freude/Weide)
  /// and voicing (leiden/reiten).
  @override
  Map<String, String> get folds => const {
    'Y': 'I',
    'y': 'i',
    'Q': 'E',
    'X': 'E',
    'q': 'e',
    '3': '1',
    'b': 'p',
    'd': 't',
    'g': 'k',
    'v': 'f',
    'z': 's',
  };

  /// A suffix with a full vowel rhymes with a stressed word: Freiheit / Zeit,
  /// Freundschaft / Kraft. Two such suffixes alone are too weak.
  @override
  bool isWeakRhyme(String f1, {required bool aFinal, required bool bFinal}) =>
      aFinal != bFinal && !'@6'.contains(f1[0]);

  static final _ending = RegExp(
    r'(?:ieren|iert|ierte|ierung|ation|ationen|ität|ungen|heit|keit|lich)$',
  );

  @override
  bool hasGrammaticalEnding(String word, int syllables) =>
      _ending.hasMatch(word);

  /// Nouns are written with a capital.
  @override
  String display(String form, int? gram) =>
      gram == nounGram ? form[0].toUpperCase() + form.substring(1) : form;

  /// Spelling before the reforms: daß, muß, Thal, thun.
  @override
  Iterable<String> spellings(String w) sync* {
    if (w.contains('ß')) yield w.replaceAll('ß', 'ss');
    if (w.contains('th')) yield w.replaceAll('th', 't');
  }

  @override
  int writtenSyllables(String w) => _vowelLetters.allMatches(w).length;
}
