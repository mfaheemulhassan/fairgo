import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Smoothly animates a car marker's rotation and visual pulse when its
/// position or heading changes between GPS updates.
class AnimatedCarMarker extends StatelessWidget {
  const AnimatedCarMarker({
    required this.headingDegrees,
    this.isAssigned = false,
    this.label,
    super.key,
  });

  final double headingDegrees;
  final bool isAssigned;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final bg = isAssigned ? AppColors.primary : AppColors.accent;
    final fg = isAssigned ? Colors.white : AppColors.onAccentContainer;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            margin: const EdgeInsets.only(bottom: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              label!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: isAssigned ? 38 : 30,
          height: isAssigned ? 38 : 30,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: isAssigned ? 3 : 2),
            boxShadow: [
              BoxShadow(
                color: bg.withValues(alpha: 0.45),
                blurRadius: isAssigned ? 12 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Transform.rotate(
            angle: headingDegrees * math.pi / 180.0,
            child: Icon(
              Icons.navigation_rounded,
              color: fg,
              size: isAssigned ? 20 : 15,
            ),
          ),
        ),
      ],
    );
  }
}
