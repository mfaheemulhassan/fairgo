import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/fairgo_button.dart';
import '../../domain/ride_model.dart';
import '../ride_controller.dart';

class FareProposalSheet extends StatelessWidget {
  const FareProposalSheet({
    required this.state,
    required this.onAdjustFare,
    required this.onPaymentChanged,
    required this.onRequestRide,
    required this.onChangeDestination,
    super.key,
  });

  final RideFlowState state;
  final ValueChanged<double> onAdjustFare;
  final ValueChanged<PaymentMethod> onPaymentChanged;
  final VoidCallback onRequestRide;
  final VoidCallback onChangeDestination;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final route = state.route;
    final breakdown = state.fareBreakdown;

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
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.destination?.title ?? '',
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (route != null)
                      Text(
                        '${AppFormatters.distanceKm(route.distanceKm)}  •  '
                        '${AppFormatters.durationMin(route.durationMin)}'
                        '${route.isEstimate ? ' (est.)' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onChangeDestination,
                child: const Text('Change'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.suggestedFairPrice,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      AppFormatters.pkr(breakdown?.suggestedFare ?? 0),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _StepButton(
                      icon: Icons.remove_rounded,
                      onTap: () {
                        AppHaptics.selection();
                        onAdjustFare(-AppConfig.fareStepPkr);
                      },
                    ),
                    Column(
                      children: [
                        Text(
                          l10n.yourOffer,
                          style: theme.textTheme.bodySmall,
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Text(
                            AppFormatters.pkr(state.proposedFare),
                            key: ValueKey(state.proposedFare),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _StepButton(
                      icon: Icons.add_rounded,
                      onTap: () {
                        AppHaptics.selection();
                        onAdjustFare(AppConfig.fareStepPkr);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.payments_outlined, size: 16),
                      const SizedBox(width: 6),
                      Text(l10n.cash),
                    ],
                  ),
                  selected: state.paymentMethod == PaymentMethod.cash,
                  onSelected: (_) => onPaymentChanged(PaymentMethod.cash),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: ChoiceChip(
                  label: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined, size: 16),
                      const SizedBox(width: 6),
                      Text(l10n.walletSoon),
                    ],
                  ),
                  selected: state.paymentMethod == PaymentMethod.wallet,
                  onSelected: (_) => onPaymentChanged(PaymentMethod.wallet),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          FairGoButton(
            label: '${l10n.requestRide} • ${AppFormatters.pkr(state.proposedFare)}',
            icon: Icons.local_taxi_rounded,
            isLoading: state.isSubmitting,
            onPressed: onRequestRide,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}
