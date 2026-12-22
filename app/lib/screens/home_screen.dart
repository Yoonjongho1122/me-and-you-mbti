import 'package:flutter/material.dart';

import '../api/api_client.dart';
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
        child: RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${state.nickname}님, 안녕하세요',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ),
                  IconButton(
                    tooltip: '로그아웃',
                    onPressed: () => _confirmLogout(context),
                    icon: const Icon(Icons.logout, size: 20, color: AppColors.muted),
                  ),
                ],
              ),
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
                        const Text(
                          '내 MBTI',
                          style: TextStyle(fontSize: 13, color: AppColors.mutedOnLavender),
                        ),
                        Text(
                          state.myMbti ?? '미정',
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
                          const Text(
                            '오늘 볼 수 있는 궁합',
                            style: TextStyle(fontSize: 13, color: AppColors.mintText),
                          ),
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
                    onPressed: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => const RelationFormScreen())),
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
                _RelationCard(key: ValueKey(r.id), relation: r),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refresh(BuildContext context) async {
    try {
      await AppScope.read(context).refresh();
    } on ApiException catch (e) {
      if (context.mounted) showApiError(context, e);
    }
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final state = AppScope.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('로그아웃할까요?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('로그아웃')),
        ],
      ),
    );
    if (ok == true) await state.logout();
  }

  Future<void> _editMyMbti(BuildContext context) async {
    final state = AppScope.read(context);
    var draft = state.myMbti ?? 'ENFP';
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
              FilledButton(onPressed: () => Navigator.pop(ctx, draft), child: Text('$draft(으)로 저장')),
            ],
          ),
        ),
      ),
    );
    if (result == null) return;
    try {
      await state.setMyMbti(result);
    } on ApiException catch (e) {
      if (context.mounted) showApiError(context, e);
    }
  }
}

class _RelationCard extends StatefulWidget {
  const _RelationCard({super.key, required this.relation});

  final Relationship relation;

  @override
  State<_RelationCard> createState() => _RelationCardState();
}

class _RelationCardState extends State<_RelationCard> {
  bool _opening = false;

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    await CompatScreen.open(context, widget.relation);
    if (mounted) setState(() => _opening = false);
  }

  void _edit() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => RelationFormScreen(relation: widget.relation)),
      );

  Future<void> _delete() async {
    final state = AppScope.read(context);
    // 지우고 나면 이 카드가 사라지므로 미리 잡아둔다.
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("'${widget.relation.nickname}' 관계를 삭제할까요?"),
        content: const Text('되돌릴 수 없어요. 오늘 쓴 궁합 횟수도 돌아오지 않아요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.pinkText),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await state.deleteRelation(widget.relation);
      messenger.showSnackBar(const SnackBar(content: Text('삭제했어요')));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  static const _tints = {
    RelationType.love: AppColors.pinkLight,
    RelationType.friend: AppColors.mintLight,
    RelationType.work: AppColors.lavenderLight,
  };

  @override
  Widget build(BuildContext context) {
    final relation = widget.relation;
    final seen = relation.seen;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _open,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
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
                    Text(
                      relation.nickname,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      '${relation.type.label} · ${relation.mbti}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              // 아직 안 본 궁합은 결과를 숨긴다 (하루 한도 때문에).
              if (seen != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      seen.tier.label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text('${seen.score}점', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ],
                )
              else
                const Text(
                  '궁합 보기',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryText),
                ),
              PopupMenuButton<VoidCallback>(
                tooltip: '${relation.nickname} 메뉴',
                icon: const Icon(Icons.more_vert, size: 20, color: AppColors.muted),
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(value: _edit, child: const Text('수정')),
                  PopupMenuItem(value: _delete, child: const Text('삭제')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
