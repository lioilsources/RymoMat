/// Rule-based Spanish grapheme-to-phoneme conversion with stress.
///
/// Vowels `a e i o u`, glides `j w`. `T`=θ (z, ce, ci), `x`=j/ge, `C`=ch,
/// `N`=ñ, `Y`=ll and y, `r` tap, `R` trill, `b`=b/v. A `'` stands before the
/// stressed vowel.
class SpanishG2P {
  const SpanishG2P();

  static const _accent = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u'};
  static final _nonLetter = RegExp(r'[^\p{L}]', unicode: true);

  static String normalize(String word) =>
      word.toLowerCase().replaceAll(_nonLetter, '');

  String toPhonemes(String word) {
    final w = normalize(word);
    final out = <String>[];
    // Positions of nuclei in `out`, and the accented one.
    final nuclei = <int>[];
    var accented = -1;
    String at(int i) => i >= 0 && i < w.length ? w[i] : '';
    bool front(String c) => c.isNotEmpty && 'eiéí'.contains(c);
    bool isVowel(String c) => c.isNotEmpty && 'aeiouáéíóúü'.contains(c);
    bool strong(String c) => c.isNotEmpty && 'aeoáéíóú'.contains(c);

    for (var i = 0; i < w.length; i++) {
      final c = w[i], n = at(i + 1);
      if (isVowel(c)) {
        final plain = _accent[c] ?? (c == 'ü' ? 'u' : c);
        final weak = c == 'i' || c == 'u' || c == 'ü';
        final prevVowel = isVowel(at(i - 1)) && !_silentU(w, i - 1);
        if (weak) {
          // Rising (tierra, ruido) or falling (aire) diphthong.
          if (isVowel(n) && n != c) {
            if (strong(n) || (plain != _plain(n) && !prevVowel)) {
              out.add(plain == 'i' ? 'j' : 'w');
              continue;
            }
          }
          if (prevVowel && out.isNotEmpty && 'aeo'.contains(out.last)) {
            out.add(plain == 'i' ? 'j' : 'w');
            continue;
          }
        }
        if (_accent.containsKey(c)) accented = out.length;
        nuclei.add(out.length);
        out.add(plain);
        continue;
      }
      switch (c) {
        case 'c':
          if (n == 'h') {
            out.add('C');
            i++;
          } else {
            out.add(front(n) ? 'T' : 'k');
          }
        case 'z':
          out.add('T');
        case 'q':
          out.add('k');
          if (n == 'u') i++;
        case 'g':
          if (n == 'u' && front(at(i + 2))) {
            out.add('g');
            i++;
          } else {
            out.add(front(n) ? 'x' : 'g');
          }
        case 'j':
          out.add('x');
        case 'h':
          break;
        case 'l' when n == 'l':
          out.add('Y');
          i++;
        case 'r':
          if (n == 'r') {
            out.add('R');
            i++;
          } else {
            out.add(i == 0 || 'nls'.contains(at(i - 1)) ? 'R' : 'r');
          }
        case 'y':
          if (isVowel(n)) {
            out.add('Y');
          } else if (out.isNotEmpty && 'aeou'.contains(out.last)) {
            out.add('j');
          } else {
            nuclei.add(out.length);
            out.add('i');
          }
        case 'v':
          out.add('b');
        case 'ñ':
          out.add('N');
        case 'x':
          out.addAll(['k', 's']);
        default:
          out.add(c);
      }
    }
    if (nuclei.isEmpty) return out.join();
    var stress = accented;
    if (stress < 0) {
      final penult = 'aeiouns'.contains(w[w.length - 1]) && nuclei.length > 1;
      stress = nuclei[nuclei.length - (penult ? 2 : 1)];
    }
    out.insert(stress, "'");
    return out.join();
  }

  static String _plain(String c) => _accent[c] ?? (c == 'ü' ? 'u' : c);

  /// The `u` of que, qui, gue, gui.
  static bool _silentU(String w, int i) =>
      w[i] == 'u' &&
      i > 0 &&
      (w[i - 1] == 'q' || w[i - 1] == 'g') &&
      i + 1 < w.length &&
      'eiéí'.contains(w[i + 1]);
}
