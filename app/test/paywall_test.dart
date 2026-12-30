import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rymomat/l10n/app_localizations.dart';
import 'package:rymomat/purchase/language_access.dart';
import 'package:rymomat/purchase/language_paywall.dart';
import 'package:rymomat/state/providers.dart';
import 'package:rymomat/storage/notebook_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  Future<(FakeLanguageStore, List<bool>)> pump(
    WidgetTester t, {
    String? price = r'$4.99',
  }) async {
    SharedPreferences.setMockInitialValues({
      'rhymeLang': 'cs',
      'freeLang': 'cs',
    });
    final store = FakeLanguageStore()..priceText = price;
    final results = <bool>[];
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWith(
            (ref) async => NotebookRepository(Directory.systemTemp),
          ),
          languageStoreProvider.overrideWithValue(store),
          passAccessProvider.overrideWithValue(FakePass()),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Consumer(
            builder: (context, ref, _) {
              ref.watch(languageAccessProvider);
              return Scaffold(
                body: TextButton(
                  onPressed: () async =>
                      results.add(await showLanguagePaywall(context, ref)),
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return (store, results);
  }

  testWidgets('buying closes the sheet and reports it open', (t) async {
    final (store, results) = await pump(t);
    expect(find.text('Ol1n Pass'), findsNothing);
    await t.tap(find.text(r'Unlock for $4.99'));
    await t.pumpAndSettle();
    expect(store.buys, 1);
    expect(find.byType(LanguagePaywall), findsNothing);
    expect(results, [true]);
  });

  testWidgets('without a product there is no buy button', (t) async {
    final (store, results) = await pump(t, price: null);
    expect(find.byType(FilledButton), findsNothing);
    await t.tap(find.text('Restore purchases'));
    await t.pumpAndSettle();
    expect(store.restores, 1);
    expect(results, isEmpty);
  });
}
