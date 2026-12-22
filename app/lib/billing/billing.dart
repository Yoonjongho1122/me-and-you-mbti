/// 스토어 결제. 프리미엄 여부는 여기서 정하지 않고 항상 서버 답을 따른다.
abstract interface class Billing {
  /// 스토어에 등록된 월 구독 가격 (예: ₩1,900). 상품이 없으면 null.
  Future<String?> monthlyPrice(String appUserId);

  /// 월 구독을 산다. 사용자가 결제창을 닫으면 false.
  Future<bool> buyMonthly(String appUserId);

  Future<void> restore(String appUserId);
}

/// 화면에 그대로 보여줄 수 있는 결제 오류.
class BillingException implements Exception {
  const BillingException(this.message);

  const BillingException.notReady() : this('결제는 아직 준비 중이에요');

  final String message;

  @override
  String toString() => 'BillingException($message)';
}

/// 결제 키가 없는 빌드에서 쓴다.
class NoBilling implements Billing {
  const NoBilling();

  @override
  Future<String?> monthlyPrice(String appUserId) async => null;

  @override
  Future<bool> buyMonthly(String appUserId) => throw const BillingException.notReady();

  @override
  Future<void> restore(String appUserId) => throw const BillingException.notReady();
}
