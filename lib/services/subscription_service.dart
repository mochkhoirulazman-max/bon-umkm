import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/constants/build_flags.dart';

class SubscriptionService {
  SubscriptionService({InAppPurchase? iap}) : _iapOverride = iap;

  static const String productMonthly = 'bon_pro_monthly';
  static const String productYearly = 'bon_pro_yearly';
  static const String productLifetime = 'bon_pro_lifetime';

  static const Set<String> allProductIds = <String>{
    productMonthly,
    productYearly,
    productLifetime,
  };

  final InAppPurchase? _iapOverride;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  List<ProductDetails> _products = const <ProductDetails>[];
  Future<void> Function(String productId)? _onEntitled;
  ValueChanged<String>? _onError;

  List<ProductDetails> get products => _products;

  InAppPurchase get _client => _iapOverride ?? InAppPurchase.instance;

  Future<void> init({
    required Future<void> Function(String productId) onEntitled,
    ValueChanged<String>? onError,
  }) async {
    if (!kIsPlayStoreBuild) return;
    _onEntitled = onEntitled;
    _onError = onError;

    await _subscription?.cancel();
    _subscription = _client.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (Object error) {
        _onError?.call('Terjadi kendala Google Play Billing: $error');
      },
    );
  }

  Future<List<ProductDetails>> loadProducts() async {
    if (!kIsPlayStoreBuild) return const <ProductDetails>[];
    try {
      final available = await _client.isAvailable();
      if (!available) return const <ProductDetails>[];
      final response = await _client.queryProductDetails(allProductIds);
      _products = response.productDetails;
      return _products;
    } catch (_) {
      return const <ProductDetails>[];
    }
  }

  ProductDetails? findProduct(String productId) {
    for (final p in _products) {
      if (p.id == productId) return p;
    }
    return null;
  }

  Future<bool> buyProduct(String productId) async {
    if (!kIsPlayStoreBuild) return false;
    final available = await _client.isAvailable();
    if (!available) {
      throw StateError('Google Play Billing tidak tersedia di perangkat ini.');
    }
    var target = findProduct(productId);
    if (target == null) {
      await loadProducts();
      target = findProduct(productId);
    }
    if (target == null) {
      throw StateError(
        'Paket $productId belum tersedia di Google Play Console.',
      );
    }
    final param = PurchaseParam(productDetails: target);
    return _client.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() async {
    if (!kIsPlayStoreBuild) return;
    final available = await _client.isAvailable();
    if (!available) {
      throw StateError('Google Play Billing tidak tersedia.');
    }
    await _client.restorePurchases();
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> updates) async {
    for (final purchase in updates) {
      if (purchase.status == PurchaseStatus.error) {
        _onError?.call(
          purchase.error?.message ?? 'Pembelian dibatalkan atau gagal.',
        );
      } else if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await _onEntitled?.call(purchase.productID);
      }

      if (purchase.pendingCompletePurchase) {
        await _client.completePurchase(purchase);
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }
}
