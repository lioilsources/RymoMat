import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:ol1n_pass/ol1n_pass.dart';

/// Ol1n Pass in RymoMat. A build without the RevenueCat keys has no Pass at
/// all: no SDK start, no button.
abstract class PassAccess {
  bool get available;
  ValueListenable<bool> get hasPass;
  Future<void> init();
  Future<void> restore();
}

class PlatformPassAccess implements PassAccess {
  static const _ios = String.fromEnvironment('RC_IOS_KEY');
  static const _android = String.fromEnvironment('RC_ANDROID_KEY');
  static const _keychain = String.fromEnvironment('PASS_KEYCHAIN_GROUP');

  @override
  bool get available =>
      (Platform.isIOS && _ios.isNotEmpty) ||
      (Platform.isAndroid && _android.isNotEmpty);

  @override
  ValueListenable<bool> get hasPass => PassService.instance.hasPass;

  @override
  Future<void> init() => PassService.instance.init(
    const PassConfig(
      appSlug: 'rymomat',
      revenueCatApiKeyIos: _ios,
      revenueCatApiKeyAndroid: _android,
      iosKeychainAccessGroup: _keychain,
    ),
  );

  @override
  Future<void> restore() => PassService.instance.restore();
}
