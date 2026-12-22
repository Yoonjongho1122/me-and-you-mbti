import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../billing/billing.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 5. 구독 화면. 결제는 스토어가, 프리미엄 여부는 서버가 정한다.
class SubscribeScreen extends StatefulWidget {
  const SubscribeScreen({super.key, this.showBack = false});

  /// 다른 화면에서 push로 열었을 때만 뒤로 버튼을 보인다.
  final bool showBack;

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SubscribeScreen(showBack: true));

  static Future<void> open(BuildContext context) => Navigator.of(context).push(route());

  @override
  State<SubscribeScreen> createState() => _SubscribeScreenState();
}

class _SubscribeScreenState extends State<SubscribeScreen> {
  /// 스토어 가격을 받기 전이나 못 받았을 때 보여준다.
  String _price = '1,900원';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadPrice();
  }

  Future<void> _loadPrice() async {
    final price = await AppScope.read(context).monthlyPrice();
    if (price != null && mounted) setState(() => _price = price);
  }

  Future<void> _buy(AppState state) => _run(() async => await state.subscribe() ? '프리미엄이 켜졌어요' : null);

  Future<void> _restore(AppState state) =>
      _run(() async => await state.restorePurchase() ? '구독을 복원했어요' : '복원할 구독이 없어요');

  /// 결제창이 두 번 뜨지 않게 한 번에 하나만 하고, 결과를 알려준다.
  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String? message;
    try {
      message = await action();
    } on BillingException catch (e) {
      message = e.message;
    } on ApiException catch (e) {
      message = e.message;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBack,
        title: const Text('프리미엄', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text(
            '궁합은 하루 20개,\nAI 상담까지',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.3),
          ),
          const SizedBox(height: 8),
          Text('월 $_price', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          const IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _PlanCard(
                    title: '무료',
                    rows: [('궁합 보기', '하루 1개'), ('AI 상담', '이용 불가'), ('답장 추천', '이용 불가')],
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _PlanCard(
                    title: '프리미엄',
                    highlighted: true,
                    rows: [('궁합 보기', '하루 20개'), ('AI 상담', '무제한'), ('답장 추천', '상담마다 3개')],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (state.isPremium)
            const SoftCard(
              color: AppColors.mintLight,
              child: Text(
                '프리미엄 이용 중이에요',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.mintText),
              ),
            )
          else
            FilledButton(
              onPressed: _busy ? null : () => _buy(state),
              child: Text(_busy ? '확인하는 중…' : '월 $_price에 시작하기'),
            ),
          const SizedBox(height: 8),
          const Text(
            '구독은 매월 자동으로 갱신돼요.\n해지는 App Store · Google Play 구독 관리에서 할 수 있어요.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.muted),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(onPressed: _busy ? null : () => _restore(state), child: const Text('구매 복원')),
              TextButton(onPressed: () {}, child: const Text('이용약관')),
              TextButton(onPressed: () {}, child: const Text('개인정보 처리방침')),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.title, required this.rows, this.highlighted = false});

  final String title;
  final List<(String, String)> rows;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: highlighted ? AppColors.lavenderLight : Colors.white,
      borderColor: highlighted ? AppColors.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              if (highlighted) const PremiumBadge(label: '추천'),
            ],
          ),
          for (final (label, value) in rows) ...[
            const SizedBox(height: 10),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
