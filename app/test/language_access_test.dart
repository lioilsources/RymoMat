import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rymo_core/rymo_core.dart';
import 'package:rymomat/purchase/language_access.dart';
import 'package:rymomat/state/providers.dart';
import 'package:rymomat/storage/notebook_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late FakeLanguageStore store;
  late FakePass pass;
  late ProviderContainer c;

  ProviderContainer open() => ProviderContainer(
    overrides: [
      repositoryProvider.overrideWith((ref) async => NotebookRepository(dir)),
      languageStoreProvider.overrideWithValue(store),
      passAccessProvider.overrideWithValue(pass),
    ],
  );
  Future<LanguageAccess> access() => c.read(languageAccessProvider.future);
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    SharedPreferences.setMockInitialValues({'rhymeLang': 'en'});
    dir = Directory.systemTemp.createTempSync('access');
    store = FakeLanguageStore();
    pass = FakePass();
    c = open();
  });
  tearDown(() {
    c.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<void> write(String text) async {
    await c.read(notebooksProvider.future);
    final n = c.read(notebooksProvider.notifier);
    final e = await n.create('A');
    await c.read(notebooksProvider.future);
    await n.save(
      e.slug,
      e.notebook.copyWith(
        poems: [NotebookPoem(title: '', text: text)],
      ),
    );
  }

  test(
    'any language is open until the first verse settles the free one',
    () async {
      expect((await access()).canUse('cs'), isTrue);
      await write('  ');
      expect((await access()).freeLang, isNull);
      await write('a line');
      final a = await access();
      expect(a.freeLang, 'en');
      expect(a.canUse('en'), isTrue);
      expect(a.canUse('cs'), isFalse);
    },
  );

  test('verses from an older version keep Czech free', () async {
    await NotebookRepository(dir).create(
      const Notebook(
        title: 'Staré',
        poems: [NotebookPoem(title: '', text: 'verš')],
      ),
    );
    final a = await access();
    expect(a.freeLang, 'cs');
    // The chosen but locked language falls back to the free one.
    expect(await c.read(activeLangProvider.future), 'cs');
  });

  test('the purchase opens everything and survives a restart', () async {
    await write('a line');
    store.grant();
    await settle();
    expect((await access()).canUse('cs'), isTrue);
    c.dispose();
    c = open();
    expect((await access()).owned, isTrue);
  });

  test('Ol1n Pass opens the languages and its end locks them again', () async {
    pass.available = true;
    await write('a line');
    await settle();
    pass.hasPass.value = true;
    await settle();
    expect((await access()).canUse('cs'), isTrue);
    await c.read(rhymeLangProvider.notifier).set('cs');
    expect(await c.read(activeLangProvider.future), 'cs');
    pass.hasPass.value = false;
    await settle();
    expect(await c.read(activeLangProvider.future), 'en');
  });

  test(
    'restore asks the store, and the Pass only when the build has one',
    () async {
      await access();
      await c.read(languageAccessProvider.notifier).restore();
      expect([store.restores, pass.restores], [1, 0]);
      pass.available = true;
      await c.read(languageAccessProvider.notifier).restore();
      expect([store.restores, pass.restores], [2, 1]);
    },
  );
}
