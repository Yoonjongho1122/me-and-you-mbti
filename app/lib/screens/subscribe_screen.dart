import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// 5. 구독 화면. 결제는 아직 가짜(7주차에 RevenueCat 연결).
class SubscribeScreen extends StatelessWidget {
  const SubscribeScreen({super.key, this.showBack = false});

  /// 다른 화면에서 push로 열었을 때만 뒤로 버튼을 보인다.
  final bool showBack;

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const SubscribeScreen(showBack: true)),
      );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: showBack,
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
          const Text('월 1,900원', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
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
                    rows: [('궁합 보기', '하루 20개'), ('AI 상담', '월 100회'), ('답장 추천', '상담마다 3개')],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (state.isPremium) ...[
            const SoftCard(
              color: AppColors.mintLight,
              child: Text(
                '프리미엄 이용 중이에요',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.mintText),
              ),
            ),
            TextButton(
              onPressed: () => state.setPremium(false),
              child: const Text('무료로 돌아가기 (개발용)'),
            ),
          ] else
            FilledButton(
              onPressed: () {
                state.setPremium(true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('프리미엄이 켜졌어요 (개발용 가짜 결제)')),
                );
              },
              child: const Text('월 1,900원으로 시작하기'),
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
              TextButton(onPressed: () {}, child: const Text('구매 복원')),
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
