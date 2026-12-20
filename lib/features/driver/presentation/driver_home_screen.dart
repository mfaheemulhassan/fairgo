import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../../core/widgets/fairgo_logo.dart';
import '../../auth/domain/user_model.dart';
import '../../auth/presentation/auth_controller.dart';

/// Clean Driver Dashboard shell (Phase 1 role preview; full bidding UI comes in Phase 2).
class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen> {
  bool _isOnline = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authControllerProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const FairGoLogo(size: 26, showWordmark: true),
        actions: [
          IconButton(
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.person_rounded),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: _isOnline ? AppColors.primary : theme.cardTheme.color,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isOnline ? 'You are Online' : 'You are Offline',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: _isOnline ? Colors.white : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hello, ${user?.name ?? 'Driver'}',
                            style: TextStyle(
                              color: _isOnline
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : theme.textTheme.bodyMedium?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isOnline,
                      activeThumbColor: AppColors.accent,
                      onChanged: (v) => setState(() => _isOnline = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    const Icon(
                      Icons.directions_car_filled_rounded,
                      size: 48,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Driver Bidding Mode',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Phase 1 focuses on the complete Passenger ride flow. Live driver bidding, document upload, and earnings analytics are queued for Phase 2.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            FairGoButton(
              label: 'Switch to Passenger Mode',
              icon: Icons.swap_horiz_rounded,
              onPressed: () async {
                await ref
                    .read(authControllerProvider.notifier)
                    .selectRole(UserRole.passenger);
                if (context.mounted) context.go('/passenger');
              },
            ),
          ],
        ),
      ),
    );
  }
}
