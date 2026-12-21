import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/relationship.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'subscribe_screen.dart';

/// 4. AI 상담 화면. 프리미엄만 쓸 수 있다.
/// 지금은 AI 대신 예시 답변을 보여준다 (6주차에 LLM 연결).
class ConsultScreen extends StatefulWidget {
  const ConsultScreen({super.key, this.relation, this.showBack = true});

  /// 궁합 화면에서 들어오면 정해져 있고, 하단 탭에서 들어오면 null.
  final Relationship? relation;
  final bool showBack;

  @override
  State<ConsultScreen> createState() => _ConsultScreenState();
}

class _ConsultScreenState extends State<ConsultScreen> {
  final _input = TextEditingController();
  final _turns = <_Turn>[];
  Relationship? _picked;

  Relationship? get _relation => widget.relation ?? _picked;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send(AppState state) {
    final text = _input.text.trim();
    if (text.isEmpty || _relation == null) return;
    if (!state.useConsult()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이번 달 상담 횟수를 다 썼어요')),
      );
      return;
    }
    setState(() {
      _turns.add(_Turn(question: text, answer: _Answer.sample()));
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = _relation;
    final locked = !state.isPremium;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBack,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('AI 상담'),
            if (r != null)
              Text(
                '${r.nickname} · ${r.mbti} · ${r.type.label}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.muted),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.mintLight,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  locked ? '프리미엄 전용' : '이번 달 ${state.consultLeftThisMonth}회 남음',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.mintText),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                if (locked)
                  const _LockedCard()
                else if (r == null)
                  _RelationPicker(
                    relations: state.relations,
                    onPick: (picked) => setState(() => _picked = picked),
                  )
                else if (_turns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Text(
                      '지금 어떤 상황인지 적어 주세요.\n상황 정리, 상대 입장, 추천 행동, 답장 3개를 드려요.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, height: 1.6, color: AppColors.muted),
                    ),
                  ),
                for (final t in _turns) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 270),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: const BoxDecoration(
                        color: AppColors.pinkLight,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                          bottomLeft: Radius.circular(18),
                          bottomRight: Radius.circular(4),
                        ),
                      ),
                      child: Text(t.question, style: const TextStyle(fontSize: 14, height: 1.5)),
                    ),
                  ),
                  _AnswerCard(answer: t.answer),
                  const SizedBox(height: 12),
                ],
                if (_turns.isNotEmpty)
                  const Text(
                    'MBTI는 참고용이에요. 상대의 마음을 단정하지 않아요.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      enabled: !locked && r != null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(state),
                      decoration: InputDecoration(
                        hintText: locked ? '프리미엄에서 쓸 수 있어요' : '지금 상황을 적어 주세요',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: '보내기',
                    onPressed: locked || r == null ? null : () => _send(state),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.arrow_upward, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Turn {
  const _Turn({required this.question, required this.answer});

  final String question;
  final _Answer answer;
}

class _Answer {
  const _Answer({
    required this.summary,
    required this.otherSide,
    required this.action,
    required this.replies,
  });

  /// AI 연결 전 예시 답변.
  factory _Answer.sample() => const _Answer(
        summary: '답장이 늦어져서 마음이 쓰이는 상황이에요.',
        otherSide: '바쁘거나 답장을 고민하고 있을 수도 있어요. 한 가지 이유로 단정하긴 어려워요.',
        action: '부담 없는 짧은 안부로 먼저 연락해 보세요.',
        replies: [
          '요즘 바쁘지? 시간 될 때 연락 줘',
          '갑자기 생각나서! 오늘 하루 어땠어?',
          '어제 얘기한 영화 봤어? 궁금해서 연락했어',
        ],
      );

  final String summary;
  final String otherSide;
  final String action;
  final List<String> replies;
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer});

  final _Answer answer;

  @override
  Widget build(BuildContext context) {
    Widget section(String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryText)),
              const SizedBox(height: 3),
              Text(body, style: const TextStyle(fontSize: 14, height: 1.5)),
            ],
          ),
        );

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('예시 답변 · AI 연결 전', style: TextStyle(fontSize: 11, color: AppColors.muted)),
          const SizedBox(height: 8),
          section('상황 정리', answer.summary),
          section('상대 입장에서 보면', answer.otherSide),
          section('추천 행동', answer.action),
          const Text('답장 추천', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primaryText)),
          const SizedBox(height: 6),
          for (final reply in answer.replies)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F2FD),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(reply, style: const TextStyle(fontSize: 14, height: 1.4))),
                  IconButton(
                    tooltip: '이 답장 복사',
                    icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.mutedOnLavender),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: reply));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('복사했어요')),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LockedCard extends StatelessWidget {
  const _LockedCard();

  @override
  Widget build(BuildContext context) {
    const perks = ['상황 정리', '상대 입장에서 보기', '추천 행동', '바로 보낼 답장 3개'];
    return SoftCard(
      color: AppColors.lavenderLight,
      radius: 24,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white,
            child: Icon(Icons.lock_outline, color: AppColors.primaryText),
          ),
          const SizedBox(height: 12),
          const Text('AI 상담은 프리미엄 전용이에요', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('지금 상황을 적으면 이런 답을 받아요.', style: TextStyle(fontSize: 14, color: AppColors.mutedOnLavender)),
          const SizedBox(height: 12),
          for (final p in perks)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 18, color: AppColors.mintText),
                  const SizedBox(width: 10),
                  Text(p, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: () => SubscribeScreen.open(context),
            child: const Text('월 1,900원으로 시작하기'),
          ),
        ],
      ),
    );
  }
}

class _RelationPicker extends StatelessWidget {
  const _RelationPicker({required this.relations, required this.onPick});

  final List<Relationship> relations;
  final ValueChanged<Relationship> onPick;

  @override
  Widget build(BuildContext context) {
    if (relations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(top: 40),
        child: Text('먼저 홈에서 관계를 추가해 주세요.', textAlign: TextAlign.center),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('누구와의 고민인가요?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in relations)
              ActionChip(
                label: Text('${r.nickname} · ${r.mbti}'),
                onPressed: () => onPick(r),
              ),
          ],
        ),
      ],
    );
  }
}
