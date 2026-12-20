import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_colors.dart';

/// On wide desktop viewports (like Chrome during development/demo),
/// constrains the app into a crisp, phone-sized ~390x844 frame.
/// On mobile devices (Android/iOS) or narrow viewports, renders full screen.
class PhoneFrameWrapper extends StatelessWidget {
  const PhoneFrameWrapper({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > AppConfig.phoneFrameBreakpoint;
        if (!isWide) {
          return child;
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;
        final bgColor = isDark
            ? const Color(0xFF060B08)
            : const Color(0xFFE4EBE7);

        return Scaffold(
          backgroundColor: bgColor,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              child: Container(
                width: AppConfig.phoneFrameWidth,
                height: (constraints.maxHeight - 32).clamp(
                  600.0,
                  AppConfig.phoneFrameHeight,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkBackground
                      : AppColors.lightBackground,
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFCBD5CE),
                    width: 6,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.16),
                      blurRadius: 40,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: Size(
                      AppConfig.phoneFrameWidth - 12,
                      (constraints.maxHeight - 44).clamp(
                        588.0,
                        AppConfig.phoneFrameHeight - 12,
                      ),
                    ),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
