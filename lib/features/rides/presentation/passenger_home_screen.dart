import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/nominatim_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_logo.dart';
import '../../auth/presentation/auth_controller.dart';
import 'ride_controller.dart';
import 'widgets/active_ride_sheet.dart';
import 'widgets/animated_car_marker.dart';
import 'widgets/cancel_ride_dialog.dart';
import 'widgets/destination_search_sheet.dart';
import 'widgets/fare_proposal_sheet.dart';
import 'widgets/offers_list_sheet.dart';

class PassengerHomeScreen extends ConsumerStatefulWidget {
  const PassengerHomeScreen({super.key});

  @override
  ConsumerState<PassengerHomeScreen> createState() =>
      _PassengerHomeScreenState();
}

class _PassengerHomeScreenState extends ConsumerState<PassengerHomeScreen> {
  final MapController _mapController = MapController();

  void _openSearchSheet() {
    final current = ref.read(rideControllerProvider);
    final labelParts = current.pickupLabel.split(',');
    final cityGuess = labelParts.isNotEmpty ? labelParts.last.trim() : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DestinationSearchSheet(
        biasCenter: current.currentLocation,
        currentCity: cityGuess,
        onSelect: (place) async {
          final distKm = LocationSearchHelper.haversineKm(
            current.currentLocation.latitude,
            current.currentLocation.longitude,
            place.lat,
            place.lng,
          );
          if (distKm > 150.0) {
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: AppColors.error,
                content: Text(
                  'Destination is ${distKm.round()} km away (max 150 km for city rides).',
                ),
              ),
            );
            return;
          }
          if (distKm < 0.2 && mounted) {
            final proceed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Very Short Trip'),
                content: const Text(
                  'Pickup and destination are less than 200 m apart. Continue anyway?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(100, 40),
                    ),
                    child: const Text('Continue'),
                  ),
                ],
              ),
            );
            if (proceed != true) return;
          }

          await ref
              .read(rideControllerProvider.notifier)
              .selectDestination(place);
          final route = ref.read(rideControllerProvider).route;
          if (route != null && route.points.length >= 2) {
            final bounds = LatLngBounds.fromPoints(route.points);
            _mapController.fitCamera(
              CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.fromLTRB(48, 120, 48, 300),
              ),
            );
          }
        },
      ),
    );
  }

  Future<void> _confirmCancel() async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const CancelRideDialog(),
    );
    if (reason != null && mounted) {
      await ref.read(rideControllerProvider.notifier).cancelRide(reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ride cancelled: $reason')),
      );
    }
  }

  Future<void> _triggerSos() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield_rounded, color: AppColors.sos),
            SizedBox(width: 8),
            Text('Emergency SOS'),
          ],
        ),
        content: const Text(
          'Emergency Numbers:\n• Police: 15\n• Rescue: 1122\n\nConfirm to log an SOS event with your live GPS coordinates for this trip.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.sos,
              minimumSize: const Size(110, 40),
            ),
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(rideControllerProvider.notifier).triggerSos();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.sos,
          content: Text('SOS alert recorded with your live location.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(rideControllerProvider);
    final auth = ref.watch(authControllerProvider);
    final isAdmin = auth.user?.isAdmin ?? false;
    final isDark = theme.brightness == Brightness.dark;

    // Keep map camera strictly synced with the passenger's real GPS / pickup coordinates.
    ref.listen<LatLng>(
      rideControllerProvider.select((s) => s.currentLocation),
      (prev, next) {
        if (prev != next &&
            ref.read(rideControllerProvider).stage == PassengerStage.idle) {
          _mapController.move(next, AppConfig.defaultZoom);
        }
      },
    );

    final markers = <Marker>[
      // Passenger pickup marker
      Marker(
        point: state.currentLocation,
        width: 44,
        height: 44,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
              ),
            ),
          ),
        ),
      ),
      // Destination marker
      if (state.destination != null)
        Marker(
          point: LatLng(state.destination!.lat, state.destination!.lng),
          width: 44,
          height: 44,
          alignment: Alignment.topCenter,
          child: const Icon(
            Icons.location_on_rounded,
            color: AppColors.error,
            size: 42,
          ),
        ),
      // Nearby ambient drivers or assigned live-tracked driver
      if (state.stage == PassengerStage.activeRide &&
          state.trackedDriverPos != null)
        Marker(
          point: state.trackedDriverPos!,
          width: 84,
          height: 62,
          child: AnimatedCarMarker(
            headingDegrees: 45,
            isAssigned: true,
            label: state.activeRide?.driverName?.split(' ').first ?? 'Driver',
          ),
        )
      else
        ...state.nearbyDrivers.map(
          (d) => Marker(
            point: LatLng(d.location.lat, d.location.lng),
            width: 34,
            height: 34,
            child: AnimatedCarMarker(headingDegrees: d.location.heading),
          ),
        ),
    ];

    return Scaffold(
      body: Stack(
        children: [
          RepaintBoundary(
            child: FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: state.currentLocation,
              initialZoom: AppConfig.defaultZoom,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate: AppConfig.osmTileUrl,
                userAgentPackageName: AppConfig.osmUserAgent,
                tileBuilder: isDark
                    ? (context, tileWidget, tile) => ColorFiltered(
                          colorFilter: const ColorFilter.matrix([
                            -0.8, 0, 0, 0, 220,
                            0, -0.8, 0, 0, 225,
                            0, 0, -0.8, 0, 220,
                            0, 0, 0, 1, 0,
                          ]),
                          child: tileWidget,
                        )
                    : null,
              ),
              if (state.route != null && state.route!.points.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: state.route!.points,
                      color: AppColors.primary,
                      strokeWidth: 5,
                      borderColor: Colors.white,
                      borderStrokeWidth: 1.5,
                    ),
                  ],
                ),
              MarkerLayer(markers: markers),
            ],
            ),
          ),

          // Top floating bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  _CircleMapAction(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Home Hub',
                    onTap: () => context.go('/home'),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => context.go('/home'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: const FairGoLogo(size: 24, showWordmark: true),
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(width: 8),
                    ActionChip(
                      backgroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                      label: const Text(
                        '← ADMIN',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      onPressed: () => context.go('/admin'),
                    ),
                  ],
                  if (auth.isDemoMode) ...[
                    const SizedBox(width: 8),
                    ActionChip(
                      backgroundColor: AppColors.accent,
                      visualDensity: VisualDensity.compact,
                      label: const Text(
                        'DEMO → DRIVER',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.onAccentContainer,
                        ),
                      ),
                      onPressed: () => context.go('/driver'),
                    ),
                  ],
                  const Spacer(),
                  _CircleMapAction(
                    icon: isDark
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    tooltip: l10n.darkMode,
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  const SizedBox(width: 8),
                  _CircleMapAction(
                    icon: Icons.person_rounded,
                    tooltip: l10n.profile,
                    onTap: () => context.push('/profile'),
                  ),
                ],
              ),
            ),
          ),

          // Re-center FAB
          Positioned(
            right: AppSpacing.md,
            bottom: state.stage == PassengerStage.idle ? 196 : 310,
            child: _CircleMapAction(
              icon: Icons.my_location_rounded,
              tooltip: 'My location',
              onTap: () async {
                await ref
                    .read(rideControllerProvider.notifier)
                    .refreshLocation();
                _mapController.move(
                  ref.read(rideControllerProvider).currentLocation,
                  AppConfig.defaultZoom,
                );
              },
            ),
          ),

          if (state.isLoadingRoute)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.black26,
                child: Center(
                  child: Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(color: AppColors.primary),
                          SizedBox(height: 12),
                          Text('Calculating best route...'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Bottom ride panel / sheets
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: _buildBottomPanel(context, state, l10n, theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(
    BuildContext context,
    RideFlowState state,
    AppLocalizations l10n,
    ThemeData theme,
  ) {
    switch (state.stage) {
      case PassengerStage.idle:
        return Container(
          key: const ValueKey('idle'),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.lg,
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
                  const Icon(
                    Icons.circle,
                    size: 10,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.pickupLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${state.nearbyDrivers.length} nearby',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              InkWell(
                onTap: _openSearchSheet,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.search_rounded,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.whereTo,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                        color: AppColors.accentDark,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

      case PassengerStage.routePreview:
        return FareProposalSheet(
          key: const ValueKey('routePreview'),
          state: state,
          onAdjustFare: (delta) =>
              ref.read(rideControllerProvider.notifier).adjustProposedFare(delta),
          onPaymentChanged: (m) =>
              ref.read(rideControllerProvider.notifier).setPaymentMethod(m),
          onRequestRide: () =>
              ref.read(rideControllerProvider.notifier).requestRide(),
          onChangeDestination: _openSearchSheet,
        );

      case PassengerStage.waitingOffers:
        return OffersListSheet(
          key: const ValueKey('waitingOffers'),
          state: state,
          onAccept: (offer) =>
              ref.read(rideControllerProvider.notifier).acceptOffer(offer),
          onDecline: (offer) =>
              ref.read(rideControllerProvider.notifier).declineOffer(offer),
          onCancel: _confirmCancel,
          onSimulateOffer: () =>
              ref.read(rideControllerProvider.notifier).simulateIncomingOffer(),
        );

      case PassengerStage.activeRide:
        return ActiveRideSheet(
          key: const ValueKey('activeRide'),
          ride: state.activeRide!,
          onSos: _triggerSos,
          onCancel: _confirmCancel,
          onCompleteDemo: () =>
              ref.read(rideControllerProvider.notifier).completeActiveRideDemo(),
          onDone: () =>
              ref.read(rideControllerProvider.notifier).finishAndReset(),
        );
    }
  }
}

class _CircleMapAction extends StatelessWidget {
  const _CircleMapAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.16),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, size: 20, color: AppColors.primary),
      ),
    );
  }
}
