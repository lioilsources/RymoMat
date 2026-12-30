import '../phon/cs_g2p.dart';
import 'en_profile.dart';
import 'profile.dart';

/// Languages with a profile.
const rhymeLanguages = {'cs', 'en'};

/// The profile of a pack language. [pronunciations] are the exceptions for
/// rule-based languages and the whole lexicon for the others.
RhymeProfile profileFor(String lang, Map<String, String> pronunciations) =>
    switch (lang) {
      'cs' => CzechProfile(g2p: CzechG2P(exceptions: pronunciations)),
      'en' => EnglishProfile(pronunciations),
      _ => throw UnsupportedError('No rhyme profile for "$lang"'),
    };

/// True when phonemes come from the pack lexicon, not from rules.
bool isLexiconLanguage(String lang) => lang == 'en';
