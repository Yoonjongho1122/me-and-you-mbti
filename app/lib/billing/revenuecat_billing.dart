import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'billing.dart';

/// RevenueCat SDK로 App Store · Google Play 결제를 한다.
class RevenueCatBilling implements Billing {
  RevenueCatBilling(this._apiKey);

  /// 앱에 넣어도 되는 공개 키. 서버용 비밀 키(sk_)를 넣으면 안 된다.
  final String _apiKey;

  String? _userId;
  Future<void> _identified = Future.value();

  @override
  Future<String?> monthlyPrice(String appUserId) async {
    try {
      await _identify(appUserId);
      return (await _monthly())?.storeProduct.priceString;
    } on PlatformException {
      // 가격을 못 받아도 화면은 열려야 한다.
      return null;
    }
  }

  @override
  Future<bool> buyMonthly(String appUserId) async {
    try {
      await _identify(appUserId);
      final package = await _monthly();
      if (package == null) throw const BillingException.notReady();
      await Purchases.purchase(PurchaseParams.package(package));
      return true;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) return false;
      throw _toBillingException(code);
    }
  }

  @override
  Future<void> restore(String appUserId) async {
    try {
      await _identify(appUserId);
      await Purchases.restorePurchases();
    } on PlatformException catch (e) {
      throw _toBillingException(PurchasesErrorHelper.getErrorCode(e));
    }
  }

  Future<Package?> _monthly() async => (await Purchases.getOfferings()).current?.monthly;

  /// SDK가 지금 로그인한 회원을 가리키게 한다. 구매가 다른 회원에게 붙지 않게 모든 호출 전에 부른다.
  Future<void> _identify(String appUserId) {
    if (_userId != appUserId) {
      _userId = appUserId;
      _identified = _startAs(appUserId);
    }
    return _identified;
  }

  Future<void> _startAs(String appUserId) async {
    try {
      if (await Purchases.isConfigured) {
        await Purchases.logIn(appUserId);
      } else {
        await Purchases.configure(PurchasesConfiguration(_apiKey)..appUserID = appUserId);
      }
    } catch (_) {
      _userId = null;
      rethrow;
    }
  }

  static BillingException _toBillingException(PurchasesErrorCode code) => BillingException(switch (code) {
        PurchasesErrorCode.paymentPendingError => '결제 승인을 기다리고 있어요. 승인되면 프리미엄이 켜져요',
        PurchasesErrorCode.networkError ||
        PurchasesErrorCode.offlineConnectionError =>
          '스토어에 연결하지 못했어요. 잠시 뒤 다시 시도해 주세요',
        PurchasesErrorCode.productAlreadyPurchasedError => '이미 구독 중이에요. 구매 복원을 눌러 주세요',
        _ => '결제하지 못했어요. 잠시 뒤 다시 시도해 주세요',
      });
}
