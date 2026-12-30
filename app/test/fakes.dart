import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rymomat/purchase/language_store.dart';
import 'package:rymomat/purchase/pass_access.dart';

class FakeLanguageStore implements LanguageStore {
  final _owned = StreamController<void>.broadcast();
  String? priceText = r'$4.99';
  int buys = 0, restores = 0;

  void grant() => _owned.add(null);

  @override
  Stream<void> get owned => _owned.stream;

  @override
  Future<String?> price() async => priceText;

  @override
  Future<void> buy() async {
    buys++;
    grant();
  }

  @override
  Future<void> restore() async => restores++;
}

class FakePass implements PassAccess {
  @override
  bool available = false;

  @override
  final ValueNotifier<bool> hasPass = ValueNotifier(false);
  int restores = 0;

  @override
  Future<void> init() async {}

  @override
  Future<void> restore() async => restores++;
}
