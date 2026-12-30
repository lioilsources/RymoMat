import 'dart:io';

import 'de_phon.dart';
import 'en_phon.dart';

/// Reads the pronunciation source of a lexicon language: CMUdict for `en`,
/// ipa-dict for `de`. [extra] are words the pack must offer although corpora
/// do not list them, [nouns] the forms written only with a capital.
({Map<String, String> phon, Set<String> nouns, List<String> extra})
readPronunciations(String lang, String path) {
  final lines = File(path).readAsLinesSync();
  switch (lang) {
    case 'en':
      final phon = parseCmudict(lines);
      return (
        phon: phon,
        nouns: const {},
        extra: [
          for (final w in phon.keys)
            if (enContraction.hasMatch(w)) w,
        ],
      );
    case 'de':
      final d = parseGermanIpa(lines);
      return (phon: d.phon, nouns: d.nouns, extra: const []);
    default:
      throw UnsupportedError('No pronunciation source for "$lang"');
  }
}
