import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rymomat/liveops.dart';

void main() {
  const poem = 'Byl pozdní večer\nprvní máj\nvečerní máj\nbyl lásky čas';

  List<String> run(String before, String after) {
    final calls = <String>[];
    reportPoemClosed(
      before,
      after,
      coreAction: (a) => calls.add('core:$a'),
      happyMoment: (m) => calls.add('happy:$m'),
    );
    return calls;
  }

  test('a finished poem reports the core action, then the happy moment', () {
    expect(run('', poem), ['core:$kPoemWritten', 'happy:$kPoemWritten']);
  });

  test('an untouched poem reports nothing', () {
    expect(run(poem, poem), isEmpty);
  });

  test('a short draft reports nothing', () {
    expect(run('', 'Byl pozdní večer\n\nprvní máj'), isEmpty);
  });

  test('the store row is hidden on iOS until the App Store id is known', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(canOpenStorePage, kAppStoreId != null);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(canOpenStorePage, isTrue);
    debugDefaultTargetPlatformOverride = null;
  });
}
