import 'package:flutter/material.dart';

import '../models/relationship.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/mbti_picker.dart';
import 'compat_screen.dart';
import 'relation_form_screen.dart';
import 'subscribe_screen.dart';

/// 1. 홈 화면.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            const Text('[닉네임]님, 안녕하세요', style: TextStyle(fontSize: 13, color: AppColors.muted)),
            const SizedBox(height: 4),
            const Text(
              '오늘은 누구랑 케미 볼까?',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.25),
            ),
            const SizedBox(height: 18),
            SoftCard(
              color: AppColors.lavenderLight,
              padding: const EdgeInsets.all(20),
              radius: 24,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('내 MBTI', style: TextStyle(fontSize: 13, color: AppColors.mutedOnLavender)),
                      Text(
                        state.myMbti,
                        style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, letterSpacing: 2),
                      ),
                      Text(
                        '등록한 관계 ${state.relations.length}개',
                        style: const TextStyle(fontSize: 13, color: AppColors.mutedOnLavender),
                      ),
                    ],
                  ),
                  OutlinedButton(
                    onPressed: () => _editMyMbti(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      minimumSize: const Size(64, 44),
                      side: const BorderSide(color: Color(0xFFCFC2F7)),
                      foregroundColor: AppColors.ink,
                    ),
                    child: const Text('변경'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SoftCard(
              color: AppColors.mintLight,
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('오늘 볼 수 있는 궁합', style: TextStyle(fontSize: 13, color: AppColors.mintText)),
                        Text(
                          '${state.compatLeftToday}개 남음',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        if (!state.isPremium)
                          const Text(
                            'AI 상담은 프리미엄 전용이에요',
                            style: TextStyle(fontSize: 12, color: AppColors.mintText),
                          ),
                      ],
                    ),
                  ),
                  if (!state.isPremium)
                    TextButton(
                      onPressed: () => SubscribeScreen.open(context),
                      child: const Text('프리미엄 보기', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('내 관계', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RelationFormScreen()),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('관계 추가'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (state.relations.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Text(
                  '아직 등록한 관계가 없어요.\n관계를 추가하고 궁합을 확인해 보세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, height: 1.6),
                ),
              ),
            for (final r in state.relations) ...[
              _RelationCard(relation: r),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editMyMbti(BuildContext context) async {
    final state = AppScope.read(context);
    var draft = state.myMbti;
    final result = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('내 MBTI', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              MbtiPicker(value: draft, onChanged: (v) => setSheet(() => draft = v)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, draft),
                child: Text('$draft(으)로 저장'),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) state.setMyMbti(result);
  }
}

class _RelationCard extends StatelessWidget {
  const _RelationCard({required this.relation});

  final Relationship relation;

  static const _tints = {
    RelationType.love: AppColors.pinkLight,
    RelationType.friend: AppColors.mintLight,
    RelationType.work: AppColors.lavenderLight,
  };

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final seen = state.hasSeenCompat(relation.id);
    final c = state.compatibilityWith(relation);

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => CompatScreen.open(context, relation),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: _tints[relation.type],
                child: Text(
                  relation.nickname.characters.first,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(relation.nickname, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(
                      '${relation.type.label} · ${relation.mbti}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              // 아직 안 본 궁합은 결과를 숨긴다 (하루 한도 때문에).
              if (seen)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      c.tier.label,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.primaryText),
                    ),
                    Text('${c.score}점', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                )
              else
                const Text(
                  '궁합 보기',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryText),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
