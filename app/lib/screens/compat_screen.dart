import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../models/compatibility.dart';
import '../models/relationship.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'consult_screen.dart';
import 'subscribe_screen.dart';

/// 3. 궁합 분석 화면.
class CompatScreen extends StatelessWidget {
  const CompatScreen({super.key, required this.relation, required this.result});

  final Relationship relation;
  final CompatResult result;

  /// 서버에서 궁합을 받아 화면을 연다. 하루 한도를 넘으면 프리미엄 안내를 띄운다.
  /// 화면을 닫을 때까지가 아니라 화면이 열릴 때 끝난다.
  static Future<void> open(BuildContext context, Relationship relation, {bool replace = false}) async {
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    final CompatResult result;
    try {
      result = await state.openCompat(relation);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      if (e.code == 'COMPAT_LIMIT_REACHED') {
        final goPremium = await _showLimit(context, isPremium: state.isPremium);
        if (!context.mounted) return;
        if (replace) navigator.pop();
        if (goPremium) unawaited(navigator.push(SubscribeScreen.route()));
      } else {
        showApiError(context, e);
        if (replace) navigator.pop();
      }
      return;
    }
    if (!context.mounted) return;
    final route = MaterialPageRoute<void>(builder: (_) => CompatScreen(relation: relation, result: result));
    unawaited(replace ? navigator.pushReplacement(route) : navigator.push(route));
  }

  static Future<bool> _showLimit(BuildContext context, {required bool isPremium}) async {
    final goPremium = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('오늘 궁합을 다 봤어요'),
        content: Text(
          isPremium
              ? '프리미엄은 하루 ${Limits.premiumCompatPerDay}개까지 볼 수 있어요. 내일 다시 볼 수 있어요.'
              : '무료는 하루 ${Limits.freeCompatPerDay}개까지 볼 수 있어요. 프리미엄은 하루 ${Limits.premiumCompatPerDay}개까지 볼 수 있어요.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('닫기')),
          if (!isPremium)
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('프리미엄 보기'),
            ),
        ],
      ),
    );
    return goPremium ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final c = result.compatibility;
    final (good, clash) = compatNotes(c);

    return Scaffold(
      appBar: AppBar(title: const Text('궁합 결과')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MbtiBubble(mbti: result.myMbti, caption: '나', color: AppColors.lavenderLight),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Icon(Icons.close, size: 20, color: AppColors.muted),
              ),
              MbtiBubble(
                mbti: relation.mbti,
                caption: '${relation.nickname} · ${relation.type.label}',
                color: AppColors.pinkLight,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SoftCard(
            color: AppColors.lavenderLight,
            padding: const EdgeInsets.all(20),
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(c.tier.label, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '${c.score}',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        const TextSpan(text: ' / 100점'),
                      ]),
                      style: const TextStyle(fontSize: 15, color: AppColors.mutedOnLavender),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: c.score / 100,
                    minHeight: 10,
                    backgroundColor: Colors.white,
                    color: AppColors.primary,
                    semanticsLabel: '100점 중 ${c.score}점',
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  '챌린저 95 · 다이아 85 · 플래티넘 75 · 골드 60 · 실버 50',
                  style: TextStyle(fontSize: 12, color: AppColors.mutedOnLavender),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('점수 내역', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          for (final row in c.axes) _AxisRow(row: row),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _NoteCard(
                    title: '잘 맞는 점',
                    body: good,
                    color: AppColors.mintLight,
                    titleColor: AppColors.mintText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _NoteCard(
                    title: '부딪히기 쉬운 점',
                    body: clash,
                    color: AppColors.pinkLight,
                    titleColor: AppColors.pinkText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ConsultScreen(relation: relation)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('이 관계로 AI 상담하기'),
                SizedBox(width: 8),
                PremiumBadge(inverted: true),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '무료는 궁합을 하루 ${Limits.freeCompatPerDay}개, 프리미엄은 하루 ${Limits.premiumCompatPerDay}개까지 볼 수 있어요.\n궁합은 재미로 보는 참고 자료예요.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, height: 1.6, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// 잘 맞는 점 / 부딪히기 쉬운 점 문구.
/// 임시 규칙이다. 조합별 문구가 생기면 바꾼다.
(String, String) compatNotes(Compatibility c) {
  bool same(String axis) => c.axes.firstWhere((r) => r.axis == axis).same;

  final good = same('S/N')
      ? '세상을 보는 방식이 비슷해서 대화가 잘 통해요.'
      : !same('E/I')
          ? '에너지 방향이 달라서 서로의 빈 곳을 채워 줘요.'
          : !same('J/P')
              ? '생활 방식이 달라서 서로 배울 점이 많아요.'
              : '비슷한 점이 많아서 편하게 지낼 수 있어요.';

  final clash = !same('S/N')
      ? '사실과 큰 그림 중 무엇부터 말할지 서로 달라요.'
      : same('E/I')
          ? '에너지 방향이 같아서 둘 다 먼저 나서지 않을 수 있어요.'
          : same('J/P')
              ? '생활 방식이 같아서 새로운 자극이 적을 수 있어요.'
              : '계획과 즉흥 사이에서 속도를 맞춰 보세요.';

  return (good, clash);
}

class _AxisRow extends StatelessWidget {
  const _AxisRow({required this.row});

  final AxisScore row;

  @override
  Widget build(BuildContext context) {
    final note = row.axis == 'T/F' ? '${row.name} · 항상 10점' : '${row.name} · ${row.same ? '같음' : '다름'}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(row.axis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: row.score / row.max,
                    minHeight: 6,
                    backgroundColor: AppColors.border,
                    color: AppColors.lavender,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              '${row.score} / ${row.max}',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.title,
    required this.body,
    required this.color,
    required this.titleColor,
  });

  final String title;
  final String body;
  final Color color;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      color: color,
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: titleColor)),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(fontSize: 13, height: 1.5)),
        ],
      ),
    );
  }
}
