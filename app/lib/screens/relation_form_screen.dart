import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../models/relationship.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/mbti_picker.dart';
import 'compat_screen.dart';

/// 2. 관계 등록 화면. relation을 주면 그 관계를 수정한다.
class RelationFormScreen extends StatefulWidget {
  const RelationFormScreen({super.key, this.relation});

  /// 수정할 관계. 새로 등록할 때는 null.
  final Relationship? relation;

  @override
  State<RelationFormScreen> createState() => _RelationFormScreenState();
}

class _RelationFormScreenState extends State<RelationFormScreen> {
  static const maxNicknameLength = 10;

  late final _nickname = TextEditingController(text: widget.relation?.nickname);
  late RelationType _type = widget.relation?.type ?? RelationType.love;
  late String _mbti = widget.relation?.mbti ?? 'ISFJ';

  bool _saving = false;

  bool get _canSave => !_saving && _nickname.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _nickname.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final state = AppScope.read(context);
    final editing = widget.relation;
    setState(() => _saving = true);
    try {
      if (editing != null) {
        await state.updateRelation(editing, nickname: _nickname.text, type: _type, mbti: _mbti);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      final r = await state.addRelation(nickname: _nickname.text, type: _type, mbti: _mbti);
      // 저장된 뒤에는 궁합을 못 열어도 이 화면을 닫는다. 남겨두면 같은 관계를 또 저장하게 된다.
      if (mounted) await CompatScreen.open(context, r, replace: true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showApiError(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.relation;
    return Scaffold(
      appBar: AppBar(title: Text(editing == null ? '관계 추가' : '관계 수정')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('별명', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          TextField(
            controller: _nickname,
            maxLength: maxNicknameLength,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: '예: 썸남, 베프, 팀장님',
              helperText: '실명 대신 별명을 써 주세요.',
              counterText: '',
            ),
          ),
          const SizedBox(height: 20),
          const Text('관계 유형', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          SegmentedButton<RelationType>(
            showSelectedIcon: false,
            segments: [
              for (final t in RelationType.values)
                ButtonSegment(value: t, label: Text(t.label)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
            style: SegmentedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              selectedBackgroundColor: AppColors.ink,
              selectedForegroundColor: Colors.white,
              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 20),
          const Text('상대 MBTI', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          MbtiPicker(value: _mbti, onChanged: (v) => setState(() => _mbti = v)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.lavenderLight,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('선택한 유형', style: TextStyle(fontSize: 14, color: AppColors.mutedOnLavender)),
                Text(_mbti, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 2)),
              ],
            ),
          ),
          if (editing != null && editing.mbti != _mbti) ...[
            const SizedBox(height: 12),
            const Text(
              'MBTI를 바꾸면 궁합을 새로 봐야 해요. 처음 보는 조합은 오늘 횟수를 1개 써요.',
              style: TextStyle(fontSize: 13, height: 1.5, color: AppColors.muted),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _canSave ? _save : null,
            child: Text(_saving
                ? '저장하는 중…'
                : editing == null
                    ? '저장하고 궁합 보기'
                    : '저장'),
          ),
        ],
      ),
    );
  }
}
