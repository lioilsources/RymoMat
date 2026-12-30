import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rymo_core/rymo_core.dart';
import 'package:rymomat/l10n/app_localizations.dart';
import 'package:rymomat/purchase/language_access.dart';
import 'package:rymomat/state/providers.dart';
import 'package:rymomat/storage/notebook_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late ProviderContainer c;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('lang');
    c = ProviderContainer(
      overrides: [
        repositoryProvider.overrideWith((ref) async => NotebookRepository(dir)),
        languageStoreProvider.overrideWithValue(FakeLanguageStore()),
        passAccessProvider.overrideWithValue(FakePass()),
      ],
    );
  });
  tearDown(() {
    c.dispose();
    dir.deleteSync(recursive: true);
  });

  test('every pack language has a rhyme profile', () {
    expect(rhymeLanguages.containsAll(bundledPacks.keys), isTrue);
  });

  test('a device without a translated language gets English texts', () {
    expect(AppLocalizations.supportedLocales.first, const Locale('en'));
  });

  test('the first device language with a pack wins', () {
    expect(defaultRhymeLang(const [Locale('cs')]), 'cs');
    expect(defaultRhymeLang(const [Locale('sk'), Locale('en')]), 'cs');
    expect(defaultRhymeLang(const [Locale('de', 'AT')]), 'de');
    expect(defaultRhymeLang(const [Locale('fr'), Locale('es')]), 'es');
    expect(defaultRhymeLang(const [Locale('fr')]), 'en');
    expect(defaultRhymeLang(const []), 'en');
  });

  test('existing notebooks keep the app in Czech after an update', () async {
    await NotebookRepository(dir).create(const Notebook(title: 'Staré'));
    expect(await c.read(rhymeLangProvider.future), 'cs');
  });

  test('a new notebook takes the chosen language and it is saved', () async {
    await c.read(rhymeLangProvider.future);
    await c.read(rhymeLangProvider.notifier).set('cs');
    final a = await c.read(notebooksProvider.notifier).create('A');
    await c.read(rhymeLangProvider.notifier).set('en');
    final b = await c.read(notebooksProvider.notifier).create('B');
    expect([a.notebook.lang, b.notebook.lang], ['cs', 'en']);
    expect(
      (await SharedPreferences.getInstance()).getString('rhymeLang'),
      'en',
    );
  });
}
