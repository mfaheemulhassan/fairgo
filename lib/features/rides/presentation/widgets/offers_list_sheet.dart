import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/offer_model.dart';
import '../../domain/pricing_config.dart';
import '../ride_controller.dart';

/// inDrive-style Searching + Live Offers bottom sheet with:
/// - Animated radar pulse + "Looking for drivers near you..."
/// - Live countdown (03:00 -> 00:00) with 60s "No drivers yet" prompt & 3-min auto-expiry
/// - Pickup/drop summary + live "Raise your offer" (+/- 10 PKR) stepper
/// - Live driver offer cards with Fair Price Meter, ETA, Accept/Decline
class OffersListSheet extends ConsumerStatefulWidget {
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
  ConsumerState<OffersListSheet> createState() => _OffersListSheetState();
}

class _OffersListSheetState extends ConsumerState<OffersListSheet>
    with SingleTickerProviderStateMixin {
  Timer? _tickTimer;
  late final AnimationController _radarCtrl;
  int _elapsedSec = 0;
  static const int _maxWaitSec = 180; // 3 minutes

  @override
  void initState() {
    super.initState();
    _radarCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSec++);
    });
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _radarCtrl.dispose();
    super.dispose();
  }

  String _formatMmSs(int totalSeconds) {
    final safe = totalSeconds.clamp(0, 3600);
    final m = (safe ~/ 60).toString().padLeft(2, '0');
    final s = (safe % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offers = widget.state.pendingOffers;
    final ride = widget.state.activeRide;
    final suggestedFare =
        widget.state.fareBreakdown?.suggestedFare ?? widget.state.proposedFare;
    final remaining = (_maxWaitSec - _elapsedSec).clamp(0, _maxWaitSec);
    final noDriversYet = offers.isEmpty && _elapsedSec >= 60 && remaining > 0;
    final expired = offers.isEmpty && remaining == 0;

    return Container(
      constraints: const BoxConstraints(maxHeight: 500),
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
            color: Colors.black.withValues(alpha: 0.16),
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

          // Header with radar pulse + countdown
          Row(
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: AnimatedBuilder(
                  animation: _radarCtrl,
                  builder: (_, _) => CustomPaint(
                    painter: _RadarPainter(_radarCtrl.value),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expired
                          ? 'Request expired'
                          : offers.isEmpty
                              ? 'Looking for drivers near you...'
                              : '${l10n.incomingOffers} (${offers.length})',
                      style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                    if (ride != null)
                      Text(
                        '${ride.pickup.name} → ${ride.dropoff.name}',
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _formatMmSs(remaining),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),

          // Visible error banner if ride creation had an issue
          if (widget.state.errorMessage != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 16, color: AppColors.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.state.errorMessage!,
                      style: const TextStyle(fontSize: 11, color: AppColors.error),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          // Live Raise-Your-Offer stepper (+/- 10 PKR)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Text(
                  'Your offer',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ref.read(rideControllerProvider.notifier).raiseOffer(-10),
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                Text(
                  AppFormatters.pkr(widget.state.proposedFare),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      ref.read(rideControllerProvider.notifier).raiseOffer(10),
                  icon: const Icon(
                    Icons.add_circle_rounded,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Body: offers list OR searching/no-drivers/expired state
          Flexible(
            child: expired
                ? EmptyStateView(
                    icon: Icons.timer_off_rounded,
                    title: 'No drivers accepted in 3 min',
                    message: 'Try raising your offer or requesting again.',
                    actionLabel: 'Try Again',
                    onAction: () => setState(() => _elapsedSec = 0),
                  )
                : noDriversYet
                    ? EmptyStateView(
                        icon: Icons.directions_car_outlined,
                        title: 'No drivers yet',
                        message:
                            'Tap + above to raise your offer, or try a different vehicle.',
                        actionLabel: 'Send Demo Offer',
                        onAction: widget.onSimulateOffer,
                      )
                    : offers.isEmpty
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SkeletonCard(height: 76),
                              const SizedBox(height: 8),
                              Text(
                                l10n.noOffersYet,
                                style: theme.textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                              TextButton(
                                onPressed: widget.onSimulateOffer,
                                child: const Text('+ Demo offer'),
                              ),
                            ],
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: offers.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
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
          const SizedBox(height: 6),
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

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2;
    final ringPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: (1 - progress) * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(center, maxR * progress, ringPaint);
    canvas.drawCircle(
      center,
      5,
      Paint()..color = AppColors.accent,
    );
  }

  @override
  bool shouldRepaint(_RadarPainter oldDelegate) =>
      oldDelegate.progress != progress;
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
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
                          const SizedBox(width: 4),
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
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: meterColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  Icon(Icons.speed_rounded, size: 13, color: meterColor),
                  const SizedBox(width: 6),
                  Text(
                    l10n.isUrdu ? assessment.urduLabel : assessment.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: meterColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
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
                      minimumSize: const Size(0, 36),
                    ),
                    child: Text(l10n.accept),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
