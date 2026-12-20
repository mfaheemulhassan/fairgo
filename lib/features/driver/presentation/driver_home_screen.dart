import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../../core/widgets/fairgo_logo.dart';
import '../../../core/widgets/state_views.dart';
import '../../rides/domain/ride_model.dart';
import 'driver_controller.dart';

class DriverHomeScreen extends ConsumerWidget {
  const DriverHomeScreen({super.key});

  Future<void> _showCounterOfferDialog(
    BuildContext context,
    WidgetRef ref,
    RideModel ride,
  ) async {
    var price = ride.proposedFarePkr + 30;
    var eta = 5;
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Counter-Offer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Passenger offered ${AppFormatters.pkr(ride.proposedFarePkr)}'),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.filled(
                    onPressed: () =>
                        setState(() => price = (price - 20).clamp(100, 50000)),
                    icon: const Icon(Icons.remove),
                  ),
                  Text(
                    AppFormatters.pkr(price),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () => setState(() => price += 20),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('ETA to pickup: $eta min'),
              Slider(
                value: eta.toDouble(),
                min: 2,
                max: 20,
                divisions: 18,
                onChanged: (v) => setState(() => eta = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 40)),
              child: const Text('Send Offer'),
            ),
          ],
        ),
      ),
    );
    if (submitted == true) {
      await ref.read(driverControllerProvider.notifier).submitOffer(
            ride: ride,
            price: price,
            etaMinutes: eta,
          );
    }
  }

  Future<void> _verifyPinAndStart(
    BuildContext context,
    WidgetRef ref,
    RideModel ride,
  ) async {
    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify Trip PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Ask ${ride.passengerName} for their 4-digit safety PIN.'),
            const SizedBox(height: 10),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: InputDecoration(
                hintText: 'e.g. ${ride.tripPin}',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(pinCtrl.text.trim() == ride.tripPin),
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    pinCtrl.dispose();
    if (ok == true) {
      await ref.read(driverControllerProvider.notifier).startTrip();
    } else if (ok == false && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Incorrect PIN. Please check with the passenger.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(driverControllerProvider);
    final ctrl = ref.read(driverControllerProvider.notifier);
    final requests = ctrl.filteredSortedRequests;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const FairGoLogo(size: 26, showWordmark: true),
        actions: [
          IconButton(
            tooltip: 'Switch to Passenger',
            onPressed: () => context.go('/passenger'),
            icon: const Icon(Icons.swap_horiz_rounded),
          ),
          IconButton(
            tooltip: 'Earnings',
            onPressed: () => context.push('/driver/earnings'),
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          IconButton(
            tooltip: 'Documents',
            onPressed: () => context.push('/driver/onboarding'),
            icon: const Icon(Icons.verified_user_outlined),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.person_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Online / Offline Header Card
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: state.isOnline ? AppColors.primary : theme.cardTheme.color,
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: state.isOnline
                    ? AppColors.primary
                    : theme.colorScheme.outline,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.isOnline ? 'Online & Receiving Rides' : 'You are Offline',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: state.isOnline ? Colors.white : null,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${state.vehicle.displayName} • ${state.vehicle.plateNumber}',
                        style: TextStyle(
                          fontSize: 12,
                          color: state.isOnline
                              ? Colors.white.withValues(alpha: 0.85)
                              : theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: state.isOnline,
                  activeThumbColor: AppColors.accent,
                  onChanged: (v) => ctrl.toggleOnline(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Active Trip Card
          if (state.activeRide != null) ...[
            _ActiveDriverTripCard(
              ride: state.activeRide!,
              onArrived: () => ctrl.markArrived(),
              onStart: () => _verifyPinAndStart(context, ref, state.activeRide!),
              onComplete: () => ctrl.completeTrip(),
              onCancel: () => ctrl.cancelActiveRide('Driver unable to reach'),
              onChat: () => context.push('/chat/${state.activeRide!.id}'),
              onDone: () => ctrl.resetAfterTrip(),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Radius Filter Chips
          Row(
            children: [
              Text('Nearby Requests', style: theme.textTheme.titleMedium),
              const Spacer(),
              ...[5.0, 8.0, 15.0].map(
                (km) => Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text('${km.toInt()} km'),
                    selected: state.radiusKm == km,
                    onSelected: (_) => ctrl.setRadiusKm(km),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          if (!state.isOnline)
            EmptyStateView(
              icon: Icons.wifi_off_rounded,
              title: 'Go Online to See Rides',
              message:
                  'Toggle online above to start receiving nearby passenger requests.',
              actionLabel: 'Go Online',
              onAction: () => ctrl.toggleOnline(true),
            )
          else if (requests.isEmpty)
            EmptyStateView(
              icon: Icons.search_off_rounded,
              title: 'No requests within ${state.radiusKm.toInt()} km',
              message: 'Expand your search radius to see more rides.',
            )
          else
            ...requests.map(
              (ride) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: AppColors.primaryContainer,
                              child: Text(
                                ride.passengerName[0],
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
                                  Text(
                                    '${ride.passengerName}  •  ★ ${AppFormatters.rating(ride.passengerRating)}',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${ctrl.distanceToPickupKm(ride).toStringAsFixed(1)} km away • Trip ${AppFormatters.distanceKm(ride.distanceKm)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              AppFormatters.pkr(ride.proposedFarePkr),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text('From: ${ride.pickup.name}', style: const TextStyle(fontSize: 13)),
                        Text('To: ${ride.dropoff.name}', style: const TextStyle(fontSize: 13)),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    _showCounterOfferDialog(context, ref, ride),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                child: const Text('Counter-Offer'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => ctrl.submitOffer(
                                  ride: ride,
                                  price: ride.proposedFarePkr,
                                  etaMinutes: 4,
                                ),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                ),
                                child: const Text('Accept Offer'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveDriverTripCard extends StatelessWidget {
  const _ActiveDriverTripCard({
    required this.ride,
    required this.onArrived,
    required this.onStart,
    required this.onComplete,
    required this.onCancel,
    required this.onChat,
    required this.onDone,
  });

  final RideModel ride;
  final VoidCallback onArrived;
  final VoidCallback onStart;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback onChat;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: AppColors.primaryContainer.withValues(alpha: 0.4),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Chip(label: Text('ACTIVE • ${ride.status.name.toUpperCase()}')),
                const Spacer(),
                IconButton(
                  tooltip: 'Chat with passenger',
                  onPressed: onChat,
                  icon: const Icon(Icons.chat_bubble_rounded, color: AppColors.primary),
                ),
              ],
            ),
            Text(
              '${ride.passengerName} — ${AppFormatters.pkr(ride.agreedFarePkr ?? ride.proposedFarePkr)}',
              style: theme.textTheme.titleMedium,
            ),
            Text('${ride.pickup.name} → ${ride.dropoff.name}'),
            const SizedBox(height: 12),
            if (ride.status == RideStatus.accepted)
              FairGoButton(label: 'I Have Arrived', onPressed: onArrived)
            else if (ride.status == RideStatus.arriving)
              FairGoButton(label: 'Verify PIN & Start Trip', onPressed: onStart)
            else if (ride.status == RideStatus.inProgress)
              FairGoButton(label: 'Complete Trip', onPressed: onComplete)
            else
              FairGoButton(label: 'Done', onPressed: onDone),
            if (!ride.status.isTerminal)
              TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
                child: const Text('Cancel Ride'),
              ),
          ],
        ),
      ),
    );
  }
}
