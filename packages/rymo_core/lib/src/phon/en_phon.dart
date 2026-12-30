/// English phonemes, one ASCII character each, from CMUdict (ARPAbet).
///
/// Vowels: `a`=AA `A`=AE `u`=AH `O`=AO `W`=AW `Y`=AY `e`=EH `R`=ER `E`=EY
/// `i`=IH `I`=IY `o`=OW `Q`=OY `U`=UH `V`=UW. Consonants keep the obvious
/// letter; `C`=CH `D`=DH `J`=JH `N`=NG `S`=SH `T`=TH `Z`=ZH. A `'` stands
/// before the vowel the rhyme starts at (last primary stress).
library;

const Map<String, String> _vowels = {
  'AA': 'a',
  'AE': 'A',
  'AH': 'u',
  'AO': 'O',
  'AW': 'W',
  'AY': 'Y',
  'EH': 'e',
  'ER': 'R',
  'EY': 'E',
  'IH': 'i',
  'IY': 'I',
  'OW': 'o',
  'OY': 'Q',
  'UH': 'U',
  'UW': 'V',
};

const Map<String, String> _consonants = {
  'B': 'b',
  'CH': 'C',
  'D': 'd',
  'DH': 'D',
  'F': 'f',
  'G': 'g',
  'HH': 'h',
  'JH': 'J',
  'K': 'k',
  'L': 'l',
  'M': 'm',
  'N': 'n',
  'NG': 'N',
  'P': 'p',
  'R': 'r',
  'S': 's',
  'SH': 'S',
  'T': 't',
  'TH': 'T',
  'V': 'v',
  'W': 'w',
  'Y': 'y',
  'Z': 'z',
  'ZH': 'Z',
};

const String enStress = "'";
const String enVowels = 'aAuOWYeREiIoQUV';

bool isEnVowel(String c) => enVowels.contains(c);

/// Converts ARPAbet (`R AY1 M`) to the one-character form (`r'Ym`), or null
/// for an unknown symbol.
String? enFromArpabet(String arpabet) {
  final out = <String>[];
  var primary = -1, secondary = -1, last = -1;
  for (final s in arpabet.split(' ')) {
    if (s.isEmpty) continue;
    final digit = s.codeUnitAt(s.length - 1) - 0x30;
    if (digit >= 0 && digit <= 2) {
      final v = _vowels[s.substring(0, s.length - 1)];
      if (v == null) return null;
      last = out.length;
      if (digit == 1) primary = last;
      if (digit == 2) secondary = last;
      out.add(v);
    } else {
      final c = _consonants[s];
      if (c == null) return null;
      out.add(c);
    }
  }
  final at = primary >= 0 ? primary : (secondary >= 0 ? secondary : last);
  if (at >= 0) out.insert(at, enStress);
  return out.join();
}

/// Parses `cmudict.dict`; the first pronunciation of a word wins.
Map<String, String> parseCmudict(Iterable<String> lines) {
  final out = <String, String>{};
  for (var l in lines) {
    final hash = l.indexOf('#');
    if (hash >= 0) l = l.substring(0, hash);
    final sp = l.indexOf(' ');
    if (sp <= 0) continue;
    final form = l.substring(0, sp);
    if (form.contains('(') || !enWord.hasMatch(form)) continue;
    if (form.length == 1 && !'aio'.contains(form)) continue;
    if (form.endsWith("'s") && !_isContraction.hasMatch(form)) continue;
    final p = enFromArpabet(l.substring(sp + 1).trim());
    if (p != null) out.putIfAbsent(form, () => p);
  }
  return out;
}

final _isContraction = RegExp(
  r"^(?:it|that|what|let|he|she|there|here|who|where|how|when)'s$",
);

/// Contractions; corpora split them, so the pack takes them from CMUdict.
final RegExp enContraction = RegExp(r"^[a-z]+(?:n't|'(?:ll|re|ve|d|m|s))$");

/// A lowercase English word; apostrophes only inside (`don't`, `o'er`).
final RegExp enWord = RegExp(r"^[a-z]+(?:'[a-z]+)*$");
