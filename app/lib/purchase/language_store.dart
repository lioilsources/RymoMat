import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

/// One-time purchase that opens every rhyme language.
const kAllLanguagesProduct = 'com.ol1n.rymomat.pack.all';

/// What the access state needs from the App Store or Google Play; tests use a
/// fake. The only file that touches `in_app_purchase`.
abstract class LanguageStore {
  /// Fires whenever the store says the languages are owned.
  Stream<void> get owned;

  /// Localized price, or null when the store has no product to offer.
  Future<String?> price();
  Future<void> buy();
  Future<void> restore();
}

class PlatformLanguageStore implements LanguageStore {
  final _owned = StreamController<void>.broadcast();
  StreamSubscription<List<PurchaseDetails>>? _sub;
  ProductDetails? _product;

  @override
  Stream<void> get owned {
    _sub ??= InAppPurchase.instance.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => debugPrint('purchase stream: $e'),
    );
    return _owned.stream;
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      // Ol1n Pass transactions belong to its own SDK.
      if (p.productID != kAllLanguagesProduct) continue;
      if (p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored) {
        _owned.add(null);
      }
      if (p.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(p);
      }
    }
  }

  Future<ProductDetails?> _load() async {
    if (_product != null) return _product;
    try {
      if (!await InAppPurchase.instance.isAvailable()) return null;
      final r = await InAppPurchase.instance.queryProductDetails({
        kAllLanguagesProduct,
      });
      return _product = r.productDetails.firstOrNull;
    } on Exception catch (e) {
      debugPrint('store: $e');
      return null;
    }
  }

  @override
  Future<String?> price() async => (await _load())?.price;

  @override
  Future<void> buy() async {
    final p = await _load();
    if (p == null) return;
    await InAppPurchase.instance.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: p),
    );
  }

  @override
  Future<void> restore() => InAppPurchase.instance.restorePurchases();
}
