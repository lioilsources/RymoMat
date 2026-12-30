/// Rule-based Brazilian Portuguese grapheme-to-phoneme conversion with stress.
///
/// Vowels `a e E i o O u` (`E O` = open é ó, only when written so), glides
/// `j w`, `N` = nasality of the vowel before it. `S`=ch/x, `Z`=j/ge, `L`=lh,
/// `H`=nh, `R`=rr and initial r. A `'` stands before the stressed vowel.
class PortugueseG2P {
  const PortugueseG2P();

  static const _base = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'E',
    'ê': 'e',
    'í': 'i',
    'ó': 'O',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ü': 'u',
  };
  static final _nonLetter = RegExp(r'[^\p{L}]', unicode: true);

  static String normalize(String word) =>
      word.toLowerCase().replaceAll(_nonLetter, '');

  static bool _isVowel(String c) =>
      c.isNotEmpty && 'aeiouáàâãéêíóôõúü'.contains(c);
  static bool _front(String c) => c.isNotEmpty && 'eiéêí'.contains(c);

  String toPhonemes(String word) {
    final w = normalize(word);
    if (w.isEmpty) return '';
    final out = <String>[];
    final nuclei = <int>[];
    var acute = -1, tilde = -1;
    String at(int i) => i >= 0 && i < w.length ? w[i] : '';

    for (var i = 0; i < w.length; i++) {
      final c = w[i], n = at(i + 1);
      final last = i == w.length - 1;
      if (_isVowel(c)) {
        final prev = at(i - 1);
        if ((c == 'i' || c == 'u') &&
            _isVowel(prev) &&
            prev != c &&
            nuclei.isNotEmpty &&
            nuclei.last == out.length - 1 &&
            !_opensSyllable(w, i)) {
          out.add(c == 'i' ? 'j' : 'w');
          continue;
        }
        // Second half of ão, ãe, õe.
        if ((prev == 'ã' || prev == 'õ') && (c == 'o' || c == 'e')) {
          out.add(c == 'o' ? 'w' : 'j');
          continue;
        }
        if (c == 'ã' || c == 'õ') {
          tilde = out.length;
        } else if (_base.containsKey(c) && c != 'à' && c != 'ü') {
          acute = out.length;
        }
        nuclei.add(out.length);
        out.add(_base[c] ?? c);
        if (c == 'ã' || c == 'õ') out.add('N');
        continue;
      }
      switch (c) {
        case 'm' || 'n':
          final vowelBefore = _isVowel(at(i - 1));
          if (c == 'n' && n == 'h') {
            out.add('H');
            i++;
          } else if (vowelBefore && !_isVowel(n) && n != 'h') {
            // A nasal vowel is never open: também.
            if (out.last == 'E') out.last = 'e';
            if (out.last == 'O') out.last = 'o';
            out.add('N');
            // Final -em, -am are nasal diphthongs.
            final end = last || (i == w.length - 2 && n == 's');
            if (end && 'eéê'.contains(at(i - 1))) out.add('j');
            if (last && c == 'm' && at(i - 1) == 'a') out.add('w');
          } else {
            out.add(c);
          }
        case 'c':
          if (n == 'h') {
            out.add('S');
            i++;
          } else {
            out.add(_front(n) ? 's' : 'k');
          }
        case 'ç':
          out.add('s');
        case 'q':
          out.add('k');
          if (n == 'u') {
            if (!_front(at(i + 2))) out.add('w');
            i++;
          }
        case 'g':
          if (n == 'u' && _isVowel(at(i + 2))) {
            out.add('g');
            if (!_front(at(i + 2))) out.add('w');
            i++;
          } else {
            out.add(_front(n) ? 'Z' : 'g');
          }
        case 'j':
          out.add('Z');
        case 'h':
          break;
        case 'l':
          if (n == 'h') {
            out.add('L');
            i++;
          } else {
            out.add(_isVowel(n) ? 'l' : 'w');
          }
        case 'r':
          if (n == 'r') {
            out.add('R');
            i++;
          } else {
            out.add(i == 0 ? 'R' : 'r');
          }
        case 's':
          if (n == 's') {
            out.add('s');
            i++;
          } else if (n == 'c' && _front(at(i + 2))) {
            out.add('s');
            i++;
          } else {
            out.add(_isVowel(at(i - 1)) && _isVowel(n) ? 'z' : 's');
          }
        case 'z':
          out.add(last ? 's' : 'z');
        case 'x':
          out.add('S');
        case 'y':
          nuclei.add(out.length);
          out.add('i');
        case 'w':
          out.add('v');
        default:
          if (out.isEmpty || out.last != c) out.add(c);
      }
    }
    if (nuclei.isEmpty) return out.join();
    var stress = acute >= 0 ? acute : tilde;
    if (stress < 0) {
      final penult = nuclei.length > 1 && _unstressedEnd.hasMatch(w);
      stress = nuclei[nuclei.length - (penult ? 2 : 1)];
    }
    // Final unstressed e, o are [i], [u].
    final end = nuclei.last;
    if (stress != end && (out[end] == 'e' || out[end] == 'o')) {
      final rest = out.sublist(end + 1).join();
      if (rest.isEmpty || rest == 's') out[end] = out[end] == 'e' ? 'i' : 'u';
    }
    out.insert(stress, "'");
    return out.join();
  }

  static final _unstressedEnd = RegExp(r'(?:[aeo]s?|am|ens?)$|em$');

  /// i, u after a vowel keep their own syllable before nh and before a
  /// closing l, m, n, r, z: rainha, raiz, ruim.
  static bool _opensSyllable(String w, int i) {
    final n = i + 1 < w.length ? w[i + 1] : '';
    if (n.isEmpty || !'lmnrz'.contains(n)) return false;
    final after = i + 2 < w.length ? w[i + 2] : '';
    if (n == 'n' && after == 'h') return true;
    return after.isEmpty || !_isVowel(after);
  }
}
