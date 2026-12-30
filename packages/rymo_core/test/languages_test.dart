import 'package:rymo_core/rymo_core.dart';
import 'package:test/test.dart';

void main() {
  group('es', () {
    final p = SpanishProfile();
    RhymeLevel lvl(String a, String b) =>
        p.classify(p.phonemize(a), p.phonemize(b));

    test('stress and sounds', () {
      const cases = {
        'corazón': "koraT'on",
        'canción': "kanTj'on",
        'casa': "k'asa",
        'reloj': "Rel'ox",
        'día': "d'ia",
        'tierra': "tj'eRa",
        'guerra': "g'eRa",
        'querer': "ker'er",
        'aire': "'ajre",
        'ruido': "Rw'ido",
        'noche': "n'oCe",
        'niño': "n'iNo",
        'calle': "k'aYe",
        'rey': "R'ej",
        'pingüino': "pingw'ino",
        'maíz': "ma'iT",
        'jugaban': "xug'aban",
        'lágrima': "l'agrima",
        'y': "'i",
        'hoy': "'oj",
      };
      cases.forEach((w, s) => expect(p.phonemize(w), s, reason: w));
    });

    test('levels', () {
      expect(lvl('canción', 'corazón'), RhymeLevel.masc);
      expect(lvl('casa', 'pasa'), RhymeLevel.full);
      expect(lvl('taza', 'casa'), RhymeLevel.looseFull);
      expect(lvl('luz', 'cruz'), RhymeLevel.masc);
      expect(lvl('noche', 'torre'), RhymeLevel.assonance);
      expect(lvl('lágrima', 'casa'), RhymeLevel.assonance);
      expect(lvl('noche', 'luna'), RhymeLevel.none);
    });
  });

  group('pt', () {
    final p = PortugueseProfile();
    RhymeLevel lvl(String a, String b) =>
        p.classify(p.phonemize(a), p.phonemize(b));

    test('stress and sounds', () {
      const cases = {
        'coração': "koras'aNw",
        'amor': "am'or",
        'casa': "k'aza",
        'noite': "n'ojti",
        'dia': "d'ia",
        'também': "taNb'eNj",
        'homem': "'omeNj",
        'cantam': "k'aNtaNw",
        'saudade': "sawd'adi",
        'brasil': "braz'iw",
        'rainha': "Ra'iHa",
        'raiz': "Ra'is",
        'mãe': "m'aNj",
        'manhã': "maH'aN",
        'filho': "f'iLu",
        'quando': "kw'aNdu",
        'querer': "ker'er",
        'chuva': "S'uva",
        'jardim': "Zard'iN",
        'história': "ist'Oria",
        'flores': "fl'oris",
        'céu': "s'Ew",
      };
      cases.forEach((w, s) => expect(p.phonemize(w), s, reason: w));
    });

    test('levels', () {
      expect(lvl('coração', 'canção'), RhymeLevel.masc);
      expect(lvl('saudade', 'cidade'), RhymeLevel.full);
      expect(lvl('céu', 'mel'), RhymeLevel.loose);
      expect(lvl('noite', 'lua'), RhymeLevel.none);
    });
  });

  group('de', () {
    final data = parseGermanIpa(
      '''
Tage\t/ˈtaːɡə/
Auflage\t/ˈaʊ̯fˌlaːɡə/
Herz\t/hɛʁt͡s/
Schmerz\t/ʃmɛʁt͡s/
Zeit\t/t͡saɪ̯t/
Freiheit\t/ˈfʁaɪ̯haɪ̯t/
Blick\t/blɪk/
Glück\t/ɡlʏk/
leben\t/ˈleːbm̩/
Leben\t/ˈleːbm̩/
geben\t/ˈɡeːbm̩/
Himmel\t/ˈhɪml̩/
Melodie\t/ˌmeloˈdiː/
wir\t/viːɐ̯/
Wasser\t/ˈvasɐ/
Tal\t/taːl/
Wohnung\t/ˈvoːnʊŋ/
Hoffnung\t/ˈhɔfnʊŋ/
0,5-Liter\t/x/
'''
          .split('\n'),
    );
    final p = GermanProfile(data.phon);
    RhymeLevel lvl(String a, String b) =>
        p.classify(p.phonemize(a), p.phonemize(b));

    test('IPA maps to one character, the last stress counts', () {
      const cases = {
        'auflage': "2fl'Ag@",
        'herz': "h'erts",
        'leben': "l'Eb@n",
        'himmel': "h'im@l",
        'melodie': "mElOd'I",
        'wir': "v'Ir",
        'wasser': "v'as6",
      };
      cases.forEach((w, s) => expect(data.phon[w], s, reason: w));
    });

    test('nouns are those written only with a capital', () {
      expect(data.nouns, contains('herz'));
      expect(data.nouns, isNot(contains('leben')));
      expect(p.display('herz', p.nounGram), 'Herz');
      expect(p.display('geben', null), 'geben');
    });

    test('levels, old spelling and unknown compounds', () {
      expect(lvl('Tage', 'Auflage'), RhymeLevel.full);
      expect(lvl('Herz', 'Schmerz'), RhymeLevel.masc);
      expect(lvl('Freiheit', 'Zeit'), RhymeLevel.weak);
      expect(lvl('Wohnung', 'Hoffnung'), RhymeLevel.none);
      expect(lvl('Blick', 'Glück'), RhymeLevel.loose);
      expect(p.phonemize('Thal'), "t'Al");
      expect(lvl('Winterzeit', 'Zeit'), isNot(RhymeLevel.none));
    });
  });
}
