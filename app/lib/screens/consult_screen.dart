import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../models/consultation.dart';
import '../models/relationship.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'subscribe_screen.dart';

/// 4. AI 상담 화면. 프리미엄만 쓸 수 있다.
/// 상담 내용은 서버에 저장하지 않아서 화면을 닫으면 사라진다.
class ConsultScreen extends StatefulWidget {
  const ConsultScreen({super.key, this.relation, this.showBack = true});

  /// 궁합 화면에서 들어오면 정해져 있고, 하단 탭에서 들어오면 null.
  final Relationship? relation;
  final bool showBack;

  @override
  State<ConsultScreen> createState() => _ConsultScreenState();
}

class _ConsultScreenState extends State<ConsultScreen> {
  static const maxSituationLength = 1000;

  final _input = TextEditingController();
  final _turns = <_Turn>[];
  int? _pickedId;
  bool _waiting = false;
  String? _error;

  /// 고른 뒤에 홈에서 수정했을 수 있어서 항상 최신 관계를 찾아 쓴다.
  Relationship? get _relation {
    final id = _pickedId;
    return widget.relation ?? (id == null ? null : AppScope.read(context).findRelation(id));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id = _pickedId;
    if (id != null && AppScope.of(context).findRelation(id) == null) {
      // 상담하던 관계가 삭제됐다. 다른 관계의 상담과 섞이지 않게 비운다.
      _pickedId = null;
      _turns.clear();
      _error = null;
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send(AppState state) async {
    final text = _input.text.trim();
    final relation = _relation;
    if (text.isEmpty || relation == null || !state.canConsult || _waiting) return;
    setState(() {
      _waiting = true;
      _error = null;
    });
    try {
      final answer = await state.consult(relation, text);
      if (!mounted || _relation?.id != relation.id) return;
      setState(() {
        _turns.add(_Turn(question: text, answer: answer));
        _input.clear();
      });
    } on ApiException catch (e) {
      // 적은 내용은 그대로 두어 바로 다시 보낼 수 있게 한다.
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _waiting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final r = _relation;
    final locked = !state.canConsult;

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
                  locked ? '프리미엄 전용' : '무제한',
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
                    onPick: (picked) => setState(() => _pickedId = picked.id),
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
                if (_waiting)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.5)),
                        SizedBox(width: 10),
                        Text('답변을 만들고 있어요', style: TextStyle(fontSize: 14, color: AppColors.muted)),
                      ],
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: AppColors.pinkText),
                      ),
                    ),
                  ),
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
                      enabled: !locked && r != null && !_waiting,
                      maxLength: maxSituationLength,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(state),
                      decoration: InputDecoration(
                        hintText: locked ? '프리미엄에서 쓸 수 있어요' : '지금 상황을 적어 주세요',
                        isDense: true,
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: '보내기',
                    onPressed: locked || r == null || _waiting ? null : () => _send(state),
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
  final Consultation answer;
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.answer});

  final Consultation answer;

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
