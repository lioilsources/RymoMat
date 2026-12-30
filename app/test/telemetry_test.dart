import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ol1n_telemetry/testing.dart';
import 'package:rymomat/telemetry.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dictionary = telemetryDictionary('1.2.3');

  test('docs/telemetry.md lists exactly the dictionary', () {
    expect(
      telemetryDocProblems(
        dictionary,
        File('../docs/telemetry.md').readAsStringSync(),
      ),
      isEmpty,
    );
  });

  test('no property is free text', () {
    expect(telemetryDictionaryProblems(dictionary), isEmpty);
  });

  test('the code sends only dictionary events, and every one of them', () {
    expect(telemetryTrackCallProblems(dictionary), isEmpty);
  });

  test('no key, no network', () async {
    expect(await telemetryNoKeyProblems(dictionary), isEmpty);
  });

  test('off means nothing', () async {
    expect(await telemetryOffProblems(dictionary), isEmpty);
  });
}
