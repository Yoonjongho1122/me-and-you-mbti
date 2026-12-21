import 'package:flutter/material.dart';

import '../theme.dart';

/// E/I, S/N, T/F, J/P 4축을 하나씩 고르는 위젯. 관계 등록과 내 MBTI 변경에서 같이 쓴다.
class MbtiPicker extends StatelessWidget {
  const MbtiPicker({super.key, required this.value, required this.onChanged});

  /// 'ISFJ' 같은 4글자.
  final String value;
  final ValueChanged<String> onChanged;

  static const _axes = [
    ('에너지 방향', [('E', '외향'), ('I', '내향')]),
    ('인식 방식', [('S', '감각'), ('N', '직관')]),
    ('판단 방식', [('T', '사고'), ('F', '감정')]),
    ('생활 방식', [('J', '판단'), ('P', '인식')]),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < _axes.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Semantics(
            label: _axes[i].$1,
            container: true,
            child: Row(
              children: [
                for (var j = 0; j < 2; j++) ...[
                  if (j > 0) const SizedBox(width: 8),
                  Expanded(
                    child: _AxisButton(
                      letter: _axes[i].$2[j].$1,
                      label: _axes[i].$2[j].$2,
                      selected: value[i] == _axes[i].$2[j].$1,
                      onTap: () {
                        final chars = value.split('');
                        chars[i] = _axes[i].$2[j].$1;
                        onChanged(chars.join());
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _AxisButton extends StatelessWidget {
  const _AxisButton({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.pinkLight : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.pinkStrong : AppColors.fieldBorder,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  letter,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(fontSize: 13, color: AppColors.mutedOnLavender),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
