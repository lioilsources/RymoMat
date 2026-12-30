import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:rymo_core/rymo_core.dart';
import 'package:test/test.dart';

/// Lines in the format of cmudict.dict.
const _dict = '''
be B IY1
beautiful B Y UW1 T AH0 F AH0 L
day D EY1
don't D OW1 N T
enough IH0 N AH1 F
eternity IH0 T ER1 N AH0 T IY0
eternity(2) IY0 T ER1 N AH0 T IY0
fine F AY1 N
idea AY0 D IY1 AH0
knight N AY1 T
light L AY1 T # comment
love L AH1 V
move M UW1 V
night N AY1 T
nation N EY1 SH AH0 N
seaside S IY1 S AY2 D
sleeping S L IY1 P IH0 NG
sofa S OW1 F AH0
station S T EY1 SH AH0 N
time T AY1 M
weeping W IY1 P IH0 NG
won't W OW1 N T
''';

void main() {
  final lex = parseCmudict(_dict.split('\n'));
  final en = EnglishProfile(lex);
  RhymeLevel lvl(String a, String b) =>
      en.classify(en.phonemize(a), en.phonemize(b));

  test(
    'ARPAbet maps to one character per phoneme, stress before the vowel',
    () {
      expect(lex['night'], "n'Yt");
      expect(lex['eternity'], "it'RnutI");
      expect(lex['seaside'], "s'IsYd");
      expect(lex["don't"], "d'ont");
      expect(lex.containsKey('eternity(2)'), isFalse);
      expect(enFromArpabet('XX1'), isNull);
    },
  );

  test('levels', () {
    expect(lvl('night', 'light'), RhymeLevel.masc);
    expect(lvl('nation', 'station'), RhymeLevel.full);
    expect(lvl('weeping', 'sleeping'), RhymeLevel.full);
    expect(lvl('knight', 'night'), RhymeLevel.identical);
    expect(lvl('eternity', 'be'), RhymeLevel.weak);
    expect(lvl('love', 'enough'), RhymeLevel.loose);
    expect(lvl('time', 'fine'), RhymeLevel.loose);
    expect(lvl('love', 'move'), RhymeLevel.none);
    expect(lvl('sofa', 'idea'), RhymeLevel.none);
    expect(en.hasGrammaticalEnding('sleeping', 2), isTrue);
    expect(en.hasGrammaticalEnding('sing', 1), isFalse);
    expect(en.hasGrammaticalEnding('heart', 1), isFalse);
  });

  test('line ends keep apostrophes and count syllables', () {
    final e = lineEndOf(en, 'The light won’t');
    expect(e.word, "won't");
    expect(e.phon, "w'ont");
    expect(lineEndOf(en, 'beautiful day').syl, 4);
  });

  test('an unknown word borrows the closest written ending', () {
    expect(lvl('blight', 'night'), RhymeLevel.masc);
    expect(lvl('frustration', 'nation'), RhymeLevel.full);
    expect(en.keysFor(en.phonemize('frustration'))!.syl, 3);
    expect(en.phonemize('q'), isEmpty);
  });

  test('analysis marks the rhyme scheme', () {
    final a = analyzePoem(en, 'the night\nthe day\nthe light\neternity');
    expect(a.lines.map((l) => l.letter), ['A', 'B', 'A', 'C']);
  });

  test('pack round trip: suggestions, slant rhymes, engine', () async {
    final dir = Directory.systemTemp.createTempSync('rymo_en');
    addTearDown(() => dir.deleteSync(recursive: true));
    final path = p.join(dir.path, 'en.rpack');
    final stats = PackWriter(lang: 'en').write(
      path,
      lexicon: [
        for (final w in lex.keys)
          if (w != 'seaside') LexEntry(w, w == 'light' ? 9 : 5),
        const LexEntry('zzyzx', 1),
      ],
      pairs: const [PairEntry('be', 'eternity', 3, 2)],
      exceptions: lex,
    );
    expect(stats.words, lex.length - 1);
    expect(stats.exceptions, 1);
    final engine = await RhymeEngine.open(path);
    addTearDown(engine.close);
    Future<List<String>> s(String w, {bool loose = true}) async => [
      for (final x in await engine.suggest(
        SuggestQuery(w, minLevel: loose ? RhymeLevel.loose : RhymeLevel.weak),
      ))
        x.word,
    ];
    expect(engine.profile.id, 'en');
    expect(await s('to be'), ['eternity']);
    expect(await s('nation'), ['station']);
    expect(await s('love'), ['enough']);
    expect(await s('love', loose: false), isEmpty);
    // Not in the pack at all: keys come from the estimate.
    expect(await s('blight'), containsAll(['light', 'night', 'knight']));
    // Too rare to be offered, but its pronunciation is known.
    expect(engine.lineEnd('seaside').phon, "s'IsYd");
    expect(engine.lineEnd("I don't").word, "don't");
  });
}
