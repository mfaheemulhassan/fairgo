import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/utils/geohash.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../rides/domain/driver_model.dart';
import '../../rides/domain/offer_model.dart';
import '../../rides/domain/ride_model.dart';
import '../../rides/presentation/ride_controller.dart';

class DriverFlowState {
  const DriverFlowState({
    this.isOnline = false,
    this.verificationStatus = VerificationStatus.approved,
    this.vehicle = const DriverVehicleInfo(
      make: 'Toyota',
      model: 'Corolla GLi',
      color: 'Silver',
      plateNumber: 'LEA-4821',
    ),
    this.documents = const DriverDocuments(),
    this.radiusKm = 8.0,
    this.driverLat = AppConfig.defaultLat,
    this.driverLng = AppConfig.defaultLng,
    this.incomingRequests = const [],
    this.activeRide,
    this.sentOffers = const [],
    this.earningsTodayPkr = 2450,
    this.earningsWeekPkr = 16800,
    this.earningsTotalPkr = 148500,
    this.weeklyBreakdown = const [1800, 2400, 2100, 3100, 2850, 2100, 2450],
  });

  final bool isOnline;
  final VerificationStatus verificationStatus;
  final DriverVehicleInfo vehicle;
  final DriverDocuments documents;
  final double radiusKm;
  final double driverLat;
  final double driverLng;
  final List<RideModel> incomingRequests;
  final RideModel? activeRide;
  final List<OfferModel> sentOffers;
  final double earningsTodayPkr;
  final double earningsWeekPkr;
  final double earningsTotalPkr;
  final List<double> weeklyBreakdown;

  bool get isVerified => verificationStatus == VerificationStatus.approved;

  DriverFlowState copyWith({
    bool? isOnline,
    VerificationStatus? verificationStatus,
    DriverVehicleInfo? vehicle,
    DriverDocuments? documents,
    double? radiusKm,
    double? driverLat,
    double? driverLng,
    List<RideModel>? incomingRequests,
    RideModel? activeRide,
    bool clearActiveRide = false,
    List<OfferModel>? sentOffers,
    double? earningsTodayPkr,
    double? earningsWeekPkr,
    double? earningsTotalPkr,
    List<double>? weeklyBreakdown,
  }) {
    return DriverFlowState(
      isOnline: isOnline ?? this.isOnline,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      vehicle: vehicle ?? this.vehicle,
      documents: documents ?? this.documents,
      radiusKm: radiusKm ?? this.radiusKm,
      driverLat: driverLat ?? this.driverLat,
      driverLng: driverLng ?? this.driverLng,
      incomingRequests: incomingRequests ?? this.incomingRequests,
      activeRide: clearActiveRide ? null : (activeRide ?? this.activeRide),
      sentOffers: sentOffers ?? this.sentOffers,
      earningsTodayPkr: earningsTodayPkr ?? this.earningsTodayPkr,
      earningsWeekPkr: earningsWeekPkr ?? this.earningsWeekPkr,
      earningsTotalPkr: earningsTotalPkr ?? this.earningsTotalPkr,
      weeklyBreakdown: weeklyBreakdown ?? this.weeklyBreakdown,
    );
  }
}

class DriverController extends Notifier<DriverFlowState> {
  static const _uuid = Uuid();
  Timer? _locationThrottleTimer;
  StreamSubscription<List<RideModel>>? _requestsSub;

  @override
  DriverFlowState build() {
    ref.onDispose(() {
      _locationThrottleTimer?.cancel();
      _requestsSub?.cancel();
    });
    return DriverFlowState(incomingRequests: _sampleRequests());
  }

  List<RideModel> _sampleRequests() {
    return [
      RideModel(
        id: 'req-demo-1',
        passengerId: 'p-101',
        passengerName: 'Ayesha Malik',
        passengerRating: 4.9,
        pickup: const RidePlace(
          name: 'Liberty Market',
          address: 'Gulberg III, Lahore',
          lat: 31.5112,
          lng: 74.3435,
        ),
        dropoff: const RidePlace(
          name: 'Emporium Mall',
          address: 'Johar Town, Lahore',
          lat: 31.4673,
          lng: 74.2662,
        ),
        distanceKm: 9.8,
        durationMin: 24,
        suggestedFarePkr: 450,
        proposedFarePkr: 420,
        status: RideStatus.requested,
        tripPin: '4829',
        createdAt: DateTime.now(),
      ),
      RideModel(
        id: 'req-demo-2',
        passengerId: 'p-102',
        passengerName: 'Hassan Raza',
        passengerRating: 4.7,
        pickup: const RidePlace(
          name: 'MM Alam Road',
          address: 'Gulberg III, Lahore',
          lat: 31.5125,
          lng: 74.3514,
        ),
        dropoff: const RidePlace(
          name: 'LUMS University',
          address: 'DHA Phase 5, Lahore',
          lat: 31.4701,
          lng: 74.4095,
        ),
        distanceKm: 8.1,
        durationMin: 20,
        suggestedFarePkr: 390,
        proposedFarePkr: 400,
        status: RideStatus.requested,
        tripPin: '7192',
        createdAt: DateTime.now(),
      ),
      RideModel(
        id: 'req-demo-3',
        passengerId: 'p-103',
        passengerName: 'Sana Tariq',
        passengerRating: 5.0,
        pickup: const RidePlace(
          name: 'FAST NUCES Lahore',
          address: 'Faisal Town, Lahore',
          lat: 31.4815,
          lng: 74.3030,
        ),
        dropoff: const RidePlace(
          name: 'Packages Mall',
          address: 'Walton Road, Lahore',
          lat: 31.4712,
          lng: 74.3547,
        ),
        distanceKm: 5.6,
        durationMin: 15,
        suggestedFarePkr: 300,
        proposedFarePkr: 310,
        status: RideStatus.requested,
        tripPin: '5510',
        createdAt: DateTime.now(),
      ),
    ];
  }

  double distanceToPickupKm(RideModel ride) {
    return _haversineKm(
      state.driverLat,
      state.driverLng,
      ride.pickup.lat,
      ride.pickup.lng,
    );
  }

  List<RideModel> get filteredSortedRequests {
    final items = state.incomingRequests
        .where((r) => distanceToPickupKm(r) <= state.radiusKm)
        .toList();
    items.sort((a, b) => distanceToPickupKm(a).compareTo(distanceToPickupKm(b)));
    return items;
  }

  void setRadiusKm(double km) {
    state = state.copyWith(radiusKm: km);
  }

  Future<void> toggleOnline(bool online) async {
    state = state.copyWith(isOnline: online);
    final auth = ref.read(authControllerProvider);
    final user = auth.user;

    if (online) {
      _startLocationUpdates();
      if (ref.read(firebaseReadyProvider) &&
          !auth.isDemoMode &&
          user != null) {
        try {
          await ref
              .read(rideRepositoryProvider)
              .updateDriverOnlineStatus(user.uid, true);
          _requestsSub?.cancel();
          _requestsSub = ref
              .read(rideRepositoryProvider)
              .watchOpenRideRequests()
              .listen((rides) {
            if (rides.isNotEmpty) {
              state = state.copyWith(incomingRequests: rides);
            }
          });
        } catch (_) {}
      }
    } else {
      _locationThrottleTimer?.cancel();
      _requestsSub?.cancel();
      if (ref.read(firebaseReadyProvider) &&
          !auth.isDemoMode &&
          user != null) {
        try {
          await ref
              .read(rideRepositoryProvider)
              .updateDriverOnlineStatus(user.uid, false);
        } catch (_) {}
      }
    }
  }

  void _startLocationUpdates() {
    _locationThrottleTimer?.cancel();
    // Throttled every 5 seconds; writes to Firestore only if moved >= 20m or first tick.
    _locationThrottleTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final auth = ref.read(authControllerProvider);
      final user = auth.user;
      if (!state.isOnline || user == null) return;
      final loc = await ref.read(locationServiceProvider).getCurrentLocation();
      final movedMeters = _haversineKm(
            state.driverLat,
            state.driverLng,
            loc.point.latitude,
            loc.point.longitude,
          ) *
          1000.0;
      if (movedMeters < 20.0) return;
      state = state.copyWith(
        driverLat: loc.point.latitude,
        driverLng: loc.point.longitude,
      );
      if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
        try {
          await ref.read(rideRepositoryProvider).updateDriverLocation(
                driverId: user.uid,
                lat: loc.point.latitude,
                lng: loc.point.longitude,
                heading: 0,
                geohash: GeohashHelper.encode(
                  loc.point.latitude,
                  loc.point.longitude,
                ),
              );
        } catch (_) {}
      }
    });
  }

  void submitOnboarding({
    required DriverVehicleInfo vehicle,
    required DriverDocuments documents,
  }) {
    state = state.copyWith(
      vehicle: vehicle,
      documents: documents,
      verificationStatus: VerificationStatus.pending,
    );
  }

  Future<void> submitOffer({
    required RideModel ride,
    required double price,
    required int etaMinutes,
  }) async {
    final user = ref.read(authControllerProvider).user;
    final offer = OfferModel(
      id: _uuid.v4(),
      rideId: ride.id,
      driverId: user?.uid ?? 'demo-driver-001',
      driverName: user?.name ?? 'Usman Tariq',
      driverPhone: user?.phone ?? '+92 301 5550101',
      driverVehicle: state.vehicle.displayName,
      driverPlate: state.vehicle.plateNumber,
      driverRating: user?.rating ?? 4.9,
      price: price,
      etaMinutes: etaMinutes,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(seconds: 60)),
    );

    final auth = ref.read(authControllerProvider);
    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).submitOffer(offer);
      } catch (_) {}
    }

    state = state.copyWith(sentOffers: [...state.sentOffers, offer]);

    // In demo mode, auto-accept the offer so the student can demonstrate the full driver trip.
    if (auth.isDemoMode) {
      final accepted = ride.transitionTo(
        RideStatus.accepted,
        driverId: offer.driverId,
        driverName: offer.driverName,
        driverVehicle: offer.driverVehicle,
        driverPlate: offer.driverPlate,
        driverRating: offer.driverRating,
        agreedFarePkr: price,
      );
      state = state.copyWith(
        activeRide: accepted,
        incomingRequests:
            state.incomingRequests.where((r) => r.id != ride.id).toList(),
      );
    }
  }

  Future<void> markArrived() async {
    final ride = state.activeRide;
    if (ride == null) return;
    final next = ride.transitionTo(RideStatus.arriving);
    state = state.copyWith(activeRide: next);
    await _syncStatus(ride.id, next.status);
  }

  Future<void> startTrip() async {
    final ride = state.activeRide;
    if (ride == null) return;
    final next = ride.transitionTo(RideStatus.inProgress);
    state = state.copyWith(activeRide: next);
    await _syncStatus(ride.id, next.status);
  }

  Future<void> completeTrip() async {
    final ride = state.activeRide;
    if (ride == null) return;
    final next = ride.transitionTo(RideStatus.completed);
    final fare = ride.agreedFarePkr ?? ride.proposedFarePkr;
    final updatedWeek = List<double>.from(state.weeklyBreakdown);
    updatedWeek[updatedWeek.length - 1] += fare;

    state = state.copyWith(
      activeRide: next,
      earningsTodayPkr: state.earningsTodayPkr + fare,
      earningsWeekPkr: state.earningsWeekPkr + fare,
      earningsTotalPkr: state.earningsTotalPkr + fare,
      weeklyBreakdown: updatedWeek,
    );
    await _syncStatus(ride.id, next.status);
  }

  Future<void> cancelActiveRide(String reason) async {
    final ride = state.activeRide;
    if (ride == null) return;
    final auth = ref.read(authControllerProvider);
    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).cancelRide(
              rideId: ride.id,
              reason: reason,
              cancelledBy: auth.user?.uid ?? 'driver',
            );
      } catch (_) {}
    }
    state = state.copyWith(clearActiveRide: true);
  }

  void resetAfterTrip() {
    state = state.copyWith(clearActiveRide: true);
  }

  Future<void> _syncStatus(String rideId, RideStatus status) async {
    final auth = ref.read(authControllerProvider);
    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).updateRideStatus(
              rideId: rideId,
              status: status,
            );
      } catch (_) {}
    }
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371.0;
    final dLat = (lat2 - lat1) * math.pi / 180;
    final dLng = (lng2 - lng1) * math.pi / 180;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180) *
            math.cos(lat2 * math.pi / 180) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}

final driverControllerProvider =
    NotifierProvider<DriverController, DriverFlowState>(
  DriverController.new,
);
