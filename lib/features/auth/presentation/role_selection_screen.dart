import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../domain/user_model.dart';
import 'auth_controller.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole _selected = UserRole.passenger;

  Future<void> _continue() async {
    await ref.read(authControllerProvider.notifier).selectRole(_selected);
    if (!mounted) return;
    if (_selected == UserRole.driver) {
      context.go('/driver');
    } else if (_selected == UserRole.admin) {
      context.go('/admin');
    } else {
      context.go('/passenger');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.chooseRole, style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.roleSubtitle, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.xxl),
              _RoleCard(
                icon: Icons.person_pin_circle_rounded,
                title: l10n.passenger,
                description: l10n.passengerDesc,
                selected: _selected == UserRole.passenger,
                onTap: () {
                  AppHaptics.selection();
                  setState(() => _selected = UserRole.passenger);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _RoleCard(
                icon: Icons.directions_car_filled_rounded,
                title: l10n.driver,
                description: l10n.driverDesc,
                selected: _selected == UserRole.driver,
                onTap: () {
                  AppHaptics.selection();
                  setState(() => _selected = UserRole.driver);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              _RoleCard(
                icon: Icons.admin_panel_settings_rounded,
                title: 'Admin Console',
                description: 'Approve drivers, monitor SOS events & tune pricing.',
                selected: _selected == UserRole.admin,
                onTap: () {
                  AppHaptics.selection();
                  setState(() => _selected = UserRole.admin);
                },
              ),
              const Spacer(),
              FairGoButton(
                label: l10n.confirm,
                icon: Icons.arrow_forward_rounded,
                onPressed: _continue,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected
            ? theme.colorScheme.primaryContainer.withValues(alpha: 0.45)
            : theme.cardTheme.color,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: selected ? AppColors.primary : theme.colorScheme.outline,
          width: selected ? 2.0 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: selected ? Colors.white : AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(description, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
