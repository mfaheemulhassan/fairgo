import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/fairgo_button.dart';
import '../../domain/ride_model.dart';

class ActiveRideSheet extends StatelessWidget {
  const ActiveRideSheet({
    required this.ride,
    required this.onSos,
    required this.onCancel,
    required this.onCompleteDemo,
    required this.onDone,
    super.key,
  });

  final RideModel ride;
  final VoidCallback onSos;
  final VoidCallback onCancel;
  final VoidCallback onCompleteDemo;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    final statusLabel = switch (ride.status) {
      RideStatus.accepted => 'Driver assigned',
      RideStatus.arriving => l10n.driverArriving,
      RideStatus.inProgress => l10n.rideInProgress,
      RideStatus.completed => l10n.rideCompleted,
      RideStatus.cancelled => l10n.rideCancelled,
      _ => l10n.findingDrivers,
    };

    final statusColor = ride.status == RideStatus.completed
        ? AppColors.success
        : ride.status == RideStatus.cancelled
            ? AppColors.error
            : AppColors.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusXl),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                AppFormatters.pkr(
                  ride.agreedFarePkr ?? ride.proposedFarePkr,
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primaryContainer,
                    child: Text(
                      (ride.driverName ?? 'D')[0].toUpperCase(),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              ride.driverName ?? 'Assigned Driver',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.star_rounded,
                              size: 15,
                              color: AppColors.accent,
                            ),
                            Text(
                              AppFormatters.rating(ride.driverRating ?? 4.8),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${ride.driverVehicle ?? ''} • ${ride.driverPlate ?? ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    onPressed: onSos,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.sos,
                      foregroundColor: Colors.white,
                    ),
                    tooltip: l10n.sos,
                    icon: const Icon(Icons.shield_rounded, size: 20),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (ride.status.isTerminal)
            FairGoButton(
              label: l10n.done,
              icon: Icons.check_rounded,
              onPressed: onDone,
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onCompleteDemo,
                    child: const Text('Complete Trip'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
