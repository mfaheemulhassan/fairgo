import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Polished FairGo vector badge mark with optional wordmark.
class FairGoLogo extends StatelessWidget {
  const FairGoLogo({
    this.size = 56,
    this.showWordmark = false,
    this.onDark = false,
    super.key,
  });

  final double size;
  final bool showWordmark;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: size * 0.3,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.route_rounded,
            color: Colors.white,
            size: size * 0.56,
          ),
          Positioned(
            right: size * 0.18,
            top: size * 0.18,
            child: Container(
              width: size * 0.18,
              height: size * 0.18,
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: size * 0.52,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              color: onDark ? Colors.white : AppColors.primaryDark,
            ),
            children: const [
              TextSpan(text: 'Fair'),
              TextSpan(
                text: 'Go',
                style: TextStyle(color: AppColors.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
