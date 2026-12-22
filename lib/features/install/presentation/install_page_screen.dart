import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../../core/widgets/fairgo_logo.dart';

/// Public `/install` page: step-by-step free PWA installation guide for
/// Android, iPhone/iPad (Safari), and Desktop, plus Share/Copy link.
class InstallPageScreen extends StatelessWidget {
  const InstallPageScreen({super.key});

  static const String _publicUrl = 'https://mobile-computing-b047c.web.app';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Install FairGo'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.go('/'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            ),
            child: Column(
              children: [
                const FairGoLogo(size: 64),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Install FairGo Free',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Works like a native app on Android, iPhone, and Desktop — no app store required.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const SelectableText(
                    _publicUrl,
                    style: TextStyle(
                      color: AppColors.accentLight,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FairGoButton(
            label: 'Copy & Share App Link',
            icon: Icons.share_rounded,
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: _publicUrl));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Copied link: https://mobile-computing-b047c.web.app'),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('How to Install', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          const _InstallStepCard(
            icon: Icons.android_rounded,
            color: AppColors.success,
            title: 'Android (Chrome)',
            steps:
                '1. Open the link in Chrome.\n2. Tap the menu (⋮) in the top right.\n3. Tap "Install app" or "Add to Home screen".\n4. Launch FairGo right from your home screen.',
          ),
          const SizedBox(height: 10),
          const _InstallStepCard(
            icon: Icons.phone_iphone_rounded,
            color: AppColors.primary,
            title: 'iPhone / iPad (Safari)',
            steps:
                '1. Open the link in Safari.\n2. Tap the Share button (square with arrow up).\n3. Scroll down and tap "Add to Home Screen".\n4. Tap "Add" — FairGo opens full-screen without browser bars.',
          ),
          const SizedBox(height: 10),
          const _InstallStepCard(
            icon: Icons.laptop_chromebook_rounded,
            color: AppColors.accentDark,
            title: 'Desktop (Chrome / Edge)',
            steps:
                '1. Open the link in Chrome or Edge.\n2. Click the Install icon on the right side of the address bar.\n3. Click "Install" to run FairGo in its own app window.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primaryContainer,
                child: Icon(Icons.download_rounded, color: AppColors.primary),
              ),
              title: const Text(
                'Android APK (Direct Download)',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Download at /downloads/FairGo.apk when available. Note: Allow install from this source.',
                style: TextStyle(fontSize: 12),
              ),
              onTap: () {
                Clipboard.setData(
                  const ClipboardData(
                    text: '$_publicUrl/downloads/FairGo.apk',
                  ),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('APK URL copied: $_publicUrl/downloads/FairGo.apk'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InstallStepCard extends StatelessWidget {
  const _InstallStepCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.steps,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String steps;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    steps,
                    style: const TextStyle(fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
