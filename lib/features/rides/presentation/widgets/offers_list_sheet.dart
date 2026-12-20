import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/offer_model.dart';
import '../../domain/pricing_config.dart';
import '../ride_controller.dart';

class OffersListSheet extends StatefulWidget {
  const OffersListSheet({
    required this.state,
    required this.onAccept,
    required this.onDecline,
    required this.onCancel,
    required this.onSimulateOffer,
    super.key,
  });

  final RideFlowState state;
  final ValueChanged<OfferModel> onAccept;
  final ValueChanged<OfferModel> onDecline;
  final VoidCallback onCancel;
  final VoidCallback onSimulateOffer;

  @override
  State<OffersListSheet> createState() => _OffersListSheetState();
}

class _OffersListSheetState extends State<OffersListSheet> {
  Timer? _tickTimer;

  @override
  void initState() {
    super.initState();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = widget.state.pendingOffers;
    final suggestedFare = widget.state.fareBreakdown?.suggestedFare ??
        widget.state.proposedFare;

    return Container(
      constraints: const BoxConstraints(maxHeight: 450),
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
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  offers.isEmpty
                      ? l10n.findingDrivers
                      : '${l10n.incomingOffers} (${offers.length})',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              TextButton(
                onPressed: widget.onSimulateOffer,
                child: const Text('+ Demo'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Flexible(
            child: offers.isEmpty
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SkeletonCard(height: 82),
                      const SizedBox(height: 8),
                      Text(
                        l10n.noOffersYet,
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                    ],
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: offers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final offer = offers[i];
                      return _OfferCard(
                        offer: offer,
                        suggestedFare: suggestedFare,
                        onAccept: () => widget.onAccept(offer),
                        onDecline: () => widget.onDecline(offer),
                      );
                    },
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: widget.onCancel,
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: Text(l10n.cancelRide),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.suggestedFare,
    required this.onAccept,
    required this.onDecline,
  });

  final OfferModel offer;
  final double suggestedFare;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final assessment = FairPriceEvaluator.evaluate(
      offerPrice: offer.price,
      suggestedPrice: suggestedFare,
    );
    final meterColor = switch (assessment.level) {
      FairPriceLevel.great => AppColors.success,
      FairPriceLevel.fair => AppColors.warning,
      FairPriceLevel.high => AppColors.error,
    };
    final remaining = offer.secondsRemaining();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1.0),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutBack,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.primaryContainer,
                    child: Text(
                      offer.driverName.isNotEmpty
                          ? offer.driverName[0].toUpperCase()
                          : 'D',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                offer.driverName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontSize: 14,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: AppColors.accent,
                            ),
                            Text(
                              AppFormatters.rating(offer.driverRating),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${offer.driverVehicle} • ${offer.driverPlate} • ${offer.etaMinutes} min',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        AppFormatters.pkr(offer.price),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        '${remaining}s left',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: remaining < 15
                              ? AppColors.error
                              : theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Fair Price Meter Bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: meterColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Icon(Icons.speed_rounded, size: 14, color: meterColor),
                    const SizedBox(width: 6),
                    Text(
                      l10n.isUrdu ? assessment.urduLabel : assessment.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: meterColor,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Suggested ${AppFormatters.pkr(suggestedFare)}',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onDecline,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      child: Text(l10n.decline),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: onAccept,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                      ),
                      child: Text(l10n.accept),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
