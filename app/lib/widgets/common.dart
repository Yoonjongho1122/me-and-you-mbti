import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../theme.dart';

/// 서버 오류를 화면 아래에 잠깐 보여준다.
void showApiError(BuildContext context, ApiException error) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));

/// 둥근 배경 카드.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.borderColor,
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: borderColor == null && color == Colors.white
            ? Border.all(color: AppColors.border)
            : borderColor == null
                ? null
                : Border.all(color: borderColor!, width: 2),
      ),
      child: child,
    );
  }
}

/// "프리미엄" 같은 작은 표시.
class PremiumBadge extends StatelessWidget {
  const PremiumBadge({super.key, this.inverted = false, this.label = '프리미엄'});

  final bool inverted;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: inverted ? Colors.white : AppColors.primary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: inverted ? AppColors.ink : Colors.white,
        ),
      ),
    );
  }
}

/// MBTI 원형 표시 (나 / 상대).
class MbtiBubble extends StatelessWidget {
  const MbtiBubble({
    super.key,
    required this.mbti,
    required this.caption,
    required this.color,
  });

  final String mbti;
  final String caption;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: color,
          child: Text(
            mbti,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(caption, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ],
    );
  }
}
