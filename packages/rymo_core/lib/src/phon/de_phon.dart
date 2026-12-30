/// German phonemes, one ASCII character each, from the IPA of ipa-dict.
///
/// Vowels: `a A`=a aː `e E X`=ɛ eː ɛː `i I`=ɪ iː `o O`=ɔ oː `u U`=ʊ uː
/// `y Y`=ʏ yː `q Q`=œ øː `@`=ə `6`=ɐ `1`=ai `2`=au `3`=oi. Consonants:
/// `S`=ʃ `Z`=ʒ `c`=ç `x` `N`=ŋ, the rest as written. A `'` stands before the
/// vowel the rhyme starts at: the last stressed one, also secondary, because
/// compounds rhyme on their last part (Auflage / Tage).
library;

const Map<String, String> _two = {
  'aɪ': '1',
  'aʊ': '2',
  'ɔɪ': '3',
  'ɔʏ': '3',
  'aː': 'A',
  'ɑː': 'A',
  'ɛː': 'X',
};

const Map<String, String> _one = {
  'a': 'a',
  'ɑ': 'a',
  'ɛ': 'e',
  'æ': 'e',
  'e': 'E',
  'ɪ': 'i',
  'i': 'I',
  'ɔ': 'o',
  'ɒ': 'o',
  'o': 'O',
  'ʊ': 'u',
  'u': 'U',
  'ʏ': 'y',
  'y': 'Y',
  'œ': 'q',
  'ø': 'Q',
  'ə': '@',
  'ɐ': '6',
  'ʌ': 'a',
  'ʁ': 'r',
  'r': 'r',
  'ɹ': 'r',
  'ʀ': 'r',
  'ɡ': 'g',
  'g': 'g',
  'ʃ': 'S',
  'ʒ': 'Z',
  'ç': 'c',
  'x': 'x',
  'ŋ': 'N',
  'θ': 's',
  'ð': 's',
  'w': 'v',
};

const String deVowels = '@aAeEXiIoOuUyYqQ6123';
const _plain = 'bdfhjklmnpstvz';

/// Converts the IPA of [form] to the one-character form, or null when it has
/// no vowel.
String? deFromIpa(String form, String ipa) {
  final s = ipa
      .replaceAll(RegExp('[/ʔ.|‿ˑ̥̊̍͡ ]'), '')
      // õ, ã → vowel + nasal mark
      .replaceAll('õ', 'õ')
      .replaceAll('ã', 'ã');
  final out = <String>[];
  var stressNext = false, stress = -1;
  void vowel(String v) {
    if (stressNext) stress = out.length;
    stressNext = false;
    out.add(v);
  }

  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    final next = i + 1 < s.length ? s[i + 1] : '';
    if (c == 'ˈ' || c == 'ˌ') {
      stressNext = true;
      continue;
    }
    // Syllabic consonant: leben, Himmel.
    if (next == '̩') {
      final written = c == 'm' && !form.endsWith('em') ? 'n' : c;
      vowel('@');
      out.add(written == 'ŋ' ? 'n' : written);
      i++;
      continue;
    }
    // Glide (second half of a diphthong was taken with its vowel).
    if (next == '̯') {
      out.add(switch (c) {
        'ɐ' || 'ʁ' => 'r',
        'i' || 'ɪ' => 'j',
        _ => 'v',
      });
      i++;
      continue;
    }
    final two = _two[c + next];
    if (two != null) {
      vowel(two);
      i++;
      if (i + 1 < s.length && s[i + 1] == '̯') i++;
      continue;
    }
    final one = _one[c];
    if (one != null) {
      if (deVowels.contains(one)) {
        vowel(one);
        if (next == 'ː') i++;
        if (i + 1 < s.length && s[i + 1] == '̃') {
          out.add('N');
          i++;
          if (i + 1 < s.length && s[i + 1] == 'ː') i++;
        }
      } else {
        out.add(one);
      }
    } else if (_plain.contains(c)) {
      out.add(c);
    }
  }
  if (stress < 0) {
    // Unmarked: monosyllables, else the first full vowel.
    stress = out.indexWhere((c) => deVowels.contains(c) && !'@6'.contains(c));
    if (stress < 0) stress = out.indexWhere(deVowels.contains);
    if (stress < 0) return null;
  }
  out.insert(stress, "'");
  return out.join();
}

/// A lowercase German word.
final RegExp deWord = RegExp(r'^[a-zäöüß]+$');

/// Parses the ipa-dict file `de.txt` (`word<TAB>/ipa/, /ipa/`). Returns the
/// phonemes by lowercase form and the forms that exist only capitalized,
/// i.e. nouns.
({Map<String, String> phon, Set<String> nouns}) parseGermanIpa(
  Iterable<String> lines,
) {
  final phon = <String, String>{};
  final nouns = <String>{}, other = <String>{};
  for (final l in lines) {
    final tab = l.indexOf('\t');
    if (tab <= 0) continue;
    final written = l.substring(0, tab);
    final form = written.toLowerCase();
    if (!deWord.hasMatch(form)) continue;
    if (written == form) {
      other.add(form);
    } else {
      nouns.add(form);
    }
    if (phon.containsKey(form)) continue;
    final p = deFromIpa(form, l.substring(tab + 1).split(',').first.trim());
    if (p != null) phon[form] = p;
  }
  return (phon: phon, nouns: nouns.difference(other));
}
