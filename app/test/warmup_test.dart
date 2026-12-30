import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rymo_core/rymo_core.dart';
import 'package:rymomat/l10n/app_localizations.dart';
import 'package:rymomat/purchase/language_access.dart';
import 'package:rymomat/state/providers.dart';
import 'package:rymomat/storage/notebook_repository.dart';
import 'package:rymomat/warmup/warmup.dart';
import 'package:rymomat/warmup/warmup_state.dart';
import 'package:rymomat/warmup/warmup_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  final words = parseWarmupWords(
    File('assets/warmup/cs.txt').readAsStringSync(),
  );
  final profile = CzechProfile();

  for (final lang in bundledPacks.keys) {
    test('$lang words are unique and match their own stem', () {
      final list = parseWarmupWords(
        File('assets/warmup/$lang.txt').readAsStringSync(),
      );
      expect(list.length, greaterThanOrEqualTo(90));
      expect(list.map((w) => w.word).toSet().length, list.length);
      for (final w in list) {
        expect(w.usedIn([slugify(w.word)]), isTrue, reason: w.word);
      }
    });
  }

  test('a day is stable and a round repeats no word', () {
    final day = DateTime(2026, 12, 30, 23, 59);
    List<String> at(DateTime d) => [
      for (final w in warmupFor(d, words)) w.word,
    ];
    expect(at(day), at(DateTime(2026, 12, 30)));
    expect(at(day), isNot(at(DateTime(2026, 12, 31))));
    final perRound = words.length ~/ 3;
    final epoch = DateTime.utc(2026, 12, 30).millisecondsSinceEpoch ~/ 86400000;
    final start = DateTime.utc(
      1970,
    ).add(Duration(days: epoch - epoch % perRound));
    final seen = <String>[
      for (var i = 0; i < perRound; i++) ...at(start.add(Duration(days: i))),
    ];
    expect(seen.toSet().length, seen.length);
  });

  final three = [
    for (final w in ['noc', 'řeka', 'vítr'])
      words.firstWhere((x) => x.word == w),
  ];

  test('inflected words, four lines and a rhyme finish the warm-up', () {
    final p = checkWarmup(
      three,
      'Do noci zvoní hrad\nnad řekou stojí\nve větru voní sad\na nic se nebojí',
      profile,
    );
    expect(p.used, [true, true, true]);
    expect(p.lines, 4);
    expect(p.done, isTrue);
  });

  test('the same word twice is not a rhyme', () {
    final p = checkWarmup(three, 'noc\nnoc\nřeka\nvítr', profile);
    expect(p.used, [true, true, true]);
    expect(p.rhymed, isFalse);
    expect(p.done, isFalse);
  });

  test('streak survives an open today and breaks on a gap', () {
    final today = DateTime(2027, 1, 2);
    expect(warmupStreak({}, today), 0);
    expect(warmupStreak({'2026-12-31', '2027-01-01'}, today), 2);
    expect(warmupStreak({'2026-12-31', '2027-01-02'}, today), 1);
  });

  test('today opens the same poem; an empty old one is dropped', () async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('warmup');
    addTearDown(() => dir.deleteSync(recursive: true));
    final c = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWith((ref) async => NotebookRepository(dir)),
        languageStoreProvider.overrideWithValue(FakeLanguageStore()),
        passAccessProvider.overrideWithValue(FakePass()),
      ],
    );
    addTearDown(c.dispose);
    Future<({String slug, int index})> open(int day, String title) async {
      await c.read(notebooksProvider.future);
      final at = await openWarmupPoem(
        c.read(notebooksProvider.notifier),
        day: DateTime(2026, 12, day),
        lang: 'cs',
        notebookTitle: 'Rozcvičky',
        poemTitle: title,
      );
      await c.read(notebooksProvider.future);
      return at;
    }

    List<String> titles(String slug) => [
      for (final p in c.read(notebooksProvider.notifier).notebook(slug)!.poems)
        p.title,
    ];

    final a = await open(29, 'a');
    expect(titles(a.slug), ['a']);
    expect(await open(29, 'other locale'), a);
    final b = await open(30, 'b');
    expect(b, (slug: a.slug, index: 0));
    expect(titles(b.slug), ['b']);
  });

  testWidgets('the header reports completion once', (tester) async {
    final text = TextEditingController();
    addTearDown(text.dispose);
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('cs'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: WarmupHeader(
            words: three,
            text: text,
            profile: profile,
            onDone: () => done++,
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.check_circle), findsNothing);
    text.text = 'noc a hrad\nřeka a sad\nvítr';
    await tester.pump();
    expect(find.byIcon(Icons.check_circle), findsNWidgets(4));
    expect(done, 0);
    text.text += '\nkonec';
    await tester.pump();
    text.text += ' a tečka';
    await tester.pump();
    expect(find.byIcon(Icons.check_circle), findsNWidgets(5));
    expect(done, 1);
  });
}
