import '../phon/cs_g2p.dart';
import 'de_profile.dart';
import 'en_profile.dart';
import 'profile.dart';
import 'romance_profiles.dart';

/// Languages with a profile.
const rhymeLanguages = {'cs', 'en', 'de', 'es', 'pt'};

/// The profile of a pack language. [pronunciations] are the exceptions for
/// rule-based languages and the whole lexicon for the others.
RhymeProfile profileFor(String lang, Map<String, String> pronunciations) =>
    switch (lang) {
      'cs' => CzechProfile(g2p: CzechG2P(exceptions: pronunciations)),
      'en' => EnglishProfile(pronunciations),
      'de' => GermanProfile(pronunciations),
      'es' => SpanishProfile(),
      'pt' => PortugueseProfile(),
      _ => throw UnsupportedError('No rhyme profile for "$lang"'),
    };

/// True when phonemes come from the pack lexicon, not from rules.
bool isLexiconLanguage(String lang) => lang == 'en' || lang == 'de';
