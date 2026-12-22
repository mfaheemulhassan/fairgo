import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/nominatim_service.dart';
import '../../../core/services/osrm_service.dart';
import '../../../core/utils/geohash.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/demo_seed_service.dart';
import '../data/ride_repository.dart';
import '../domain/driver_model.dart';
import '../domain/offer_model.dart';
import '../domain/pricing_config.dart';
import '../domain/ride_model.dart';
import '../domain/safety_and_places_models.dart';

final rideRepositoryProvider = Provider<RideRepository>(
  (ref) => RideRepository(),
);

enum PassengerStage {
  idle,
  routePreview,
  waitingOffers,
  activeRide,
}

class RideFlowState {
  const RideFlowState({
    this.stage = PassengerStage.idle,
    this.currentLocation = const LatLng(
      AppConfig.defaultLat,
      AppConfig.defaultLng,
    ),
    this.pickupLabel = 'Islamabad, Pakistan',
    this.locationNotice,
    this.destination,
    this.route,
    this.pricingConfig = const PricingConfig(),
    this.fareBreakdown,
    this.proposedFare = AppConfig.defaultMinFarePkr,
    this.paymentMethod = PaymentMethod.cash,
    this.nearbyDrivers = const [],
    this.activeRide,
    this.offers = const [],
    this.trackedDriverPos,
    this.isLoadingRoute = false,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final PassengerStage stage;
  final LatLng currentLocation;
  final String pickupLabel;
  final String? locationNotice;
  final PlaceSuggestion? destination;
  final RouteResult? route;
  final PricingConfig pricingConfig;
  final FareBreakdown? fareBreakdown;
  final double proposedFare;
  final PaymentMethod paymentMethod;
  final List<DriverModel> nearbyDrivers;
  final RideModel? activeRide;
  final List<OfferModel> offers;
  final LatLng? trackedDriverPos;
  final bool isLoadingRoute;
  final bool isSubmitting;
  final String? errorMessage;

  List<OfferModel> get pendingOffers =>
      offers.where((o) => o.status == OfferStatus.pending).toList();

  RideFlowState copyWith({
    PassengerStage? stage,
    LatLng? currentLocation,
    String? pickupLabel,
    String? locationNotice,
    bool clearLocationNotice = false,
    PlaceSuggestion? destination,
    bool clearDestination = false,
    RouteResult? route,
    bool clearRoute = false,
    PricingConfig? pricingConfig,
    FareBreakdown? fareBreakdown,
    bool clearFareBreakdown = false,
    double? proposedFare,
    PaymentMethod? paymentMethod,
    List<DriverModel>? nearbyDrivers,
    RideModel? activeRide,
    bool clearActiveRide = false,
    List<OfferModel>? offers,
    LatLng? trackedDriverPos,
    bool clearTrackedDriverPos = false,
    bool? isLoadingRoute,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RideFlowState(
      stage: stage ?? this.stage,
      currentLocation: currentLocation ?? this.currentLocation,
      pickupLabel: pickupLabel ?? this.pickupLabel,
      locationNotice:
          clearLocationNotice ? null : (locationNotice ?? this.locationNotice),
      destination: clearDestination ? null : (destination ?? this.destination),
      route: clearRoute ? null : (route ?? this.route),
      pricingConfig: pricingConfig ?? this.pricingConfig,
      fareBreakdown:
          clearFareBreakdown ? null : (fareBreakdown ?? this.fareBreakdown),
      proposedFare: proposedFare ?? this.proposedFare,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      nearbyDrivers: nearbyDrivers ?? this.nearbyDrivers,
      activeRide: clearActiveRide ? null : (activeRide ?? this.activeRide),
      offers: offers ?? this.offers,
      trackedDriverPos: clearTrackedDriverPos
          ? null
          : (trackedDriverPos ?? this.trackedDriverPos),
      isLoadingRoute: isLoadingRoute ?? this.isLoadingRoute,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class RideController extends Notifier<RideFlowState> {
  static const _uuid = Uuid();
  Timer? _carSimTimer;
  Timer? _trackingTimer;
  Timer? _offerSimTimer;
  StreamSubscription<List<OfferModel>>? _offersSub;
  StreamSubscription<RideModel?>? _rideSub;
  int _trackingStep = 0;

  @override
  RideFlowState build() {
    ref.onDispose(() {
      _carSimTimer?.cancel();
      _trackingTimer?.cancel();
      _offerSimTimer?.cancel();
      _offersSub?.cancel();
      _rideSub?.cancel();
    });

    final initialDrivers = DemoSeedService.buildSampleDrivers();
    Future.microtask(_bootstrap);
    return RideFlowState(nearbyDrivers: initialDrivers);
  }

  Future<void> _bootstrap() async {
    await refreshLocation();
    _startAmbientDriverMovement();

    if (ref.read(firebaseReadyProvider) &&
        !ref.read(authControllerProvider).isDemoMode) {
      final config = await ref.read(rideRepositoryProvider).fetchPricingConfig();
      state = state.copyWith(pricingConfig: config);
    }
  }

  Future<void> refreshLocation() async {
    final loc = await ref.read(locationServiceProvider).getCurrentLocation();
    final drivers = DemoSeedService.buildSampleDrivers(
      centerLat: loc.point.latitude,
      centerLng: loc.point.longitude,
    );
    state = state.copyWith(
      currentLocation: loc.point,
      nearbyDrivers: drivers,
      locationNotice: loc.message,
      clearLocationNotice: loc.message == null,
    );
    final label = await ref
        .read(nominatimServiceProvider)
        .reverseGeocode(loc.point.latitude, loc.point.longitude);
    state = state.copyWith(pickupLabel: label);
  }

  void _startAmbientDriverMovement() {
    _carSimTimer?.cancel();
    final rand = math.Random();
    _carSimTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (state.stage == PassengerStage.activeRide) return;
      final moved = state.nearbyDrivers.map((d) {
        final dLat = (rand.nextDouble() - 0.5) * 0.0009;
        final dLng = (rand.nextDouble() - 0.5) * 0.0009;
        final lat = d.location.lat + dLat;
        final lng = d.location.lng + dLng;
        final heading = (math.atan2(dLng, dLat) * 180 / math.pi) % 360;
        return d.copyWith(
          location: DriverLocation(lat: lat, lng: lng, heading: heading),
          geohash: GeohashHelper.encode(lat, lng),
        );
      }).toList();
      state = state.copyWith(nearbyDrivers: moved);
    });
  }

  Future<void> selectDestination(PlaceSuggestion place) async {
    state = state.copyWith(
      destination: place,
      isLoadingRoute: true,
      clearError: true,
    );
    try {
      final route = await ref.read(osrmServiceProvider).getRoute(
            state.currentLocation,
            LatLng(place.lat, place.lng),
          );
      final breakdown = PricingCalculator.calculate(
        distanceKm: route.distanceKm,
        durationMin: route.durationMin,
        config: state.pricingConfig,
      );
      state = state.copyWith(
        route: route,
        fareBreakdown: breakdown,
        proposedFare: breakdown.suggestedFare,
        stage: PassengerStage.routePreview,
        isLoadingRoute: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingRoute: false,
        errorMessage: 'Could not calculate route. Please try again.',
      );
    }
  }

  void adjustProposedFare(double delta) {
    final minFare = state.fareBreakdown?.minAllowedFare ??
        state.pricingConfig.minFarePkr * 0.85;
    final next = PricingCalculator.adjustOffer(
      currentOffer: state.proposedFare,
      delta: delta,
      minFare: minFare,
    );
    state = state.copyWith(proposedFare: next);
  }

  void setPaymentMethod(PaymentMethod method) {
    state = state.copyWith(paymentMethod: method);
  }

  void clearRouteSelection() {
    state = state.copyWith(
      stage: PassengerStage.idle,
      clearDestination: true,
      clearRoute: true,
      clearFareBreakdown: true,
      offers: const [],
    );
  }

  /// Reads global Firestore `config/demo` `{ simulator: true/false }` so an admin
  /// toggle works across every passenger's phone.
  Future<bool> _isGlobalDemoSimulatorOn() async {
    if (!ref.read(firebaseReadyProvider)) return false;
    try {
      final doc = await FirebaseFirestore.instance
          .collection(AppConfig.configCollection)
          .doc('demo')
          .get()
          .timeout(const Duration(seconds: 3));
      if (doc.exists && doc.data() != null) {
        return (doc.data()!['simulator'] as bool?) ?? false;
      }
    } catch (_) {}
    return false;
  }

  Future<void> raiseOffer(double delta) async {
    final current = state.activeRide;
    if (current == null) return;
    final nextFare = (current.proposedFarePkr + delta).clamp(50.0, 50000.0);
    final updated = current.copyWith(proposedFarePkr: nextFare);
    state = state.copyWith(activeRide: updated, proposedFare: nextFare);
    final auth = ref.read(authControllerProvider);
    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await FirebaseFirestore.instance
            .collection(AppConfig.ridesCollection)
            .doc(current.id)
            .update({'proposedFarePkr': nextFare});
      } catch (_) {}
    }
  }

  Future<void> requestRide() async {
    final dest = state.destination;
    final route = state.route;
    final auth = ref.read(authControllerProvider);
    final user = auth.user;
    if (dest == null || route == null) {
      state = state.copyWith(
        errorMessage: 'Please select a destination first.',
      );
      return;
    }
    if (user == null) {
      state = state.copyWith(
        errorMessage: 'Please sign in before requesting a ride.',
      );
      return;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);

    final ride = RideModel(
      id: _uuid.v4(),
      passengerId: user.uid,
      passengerName: user.name,
      pickup: RidePlace(
        name: state.pickupLabel,
        address: state.pickupLabel,
        lat: state.currentLocation.latitude,
        lng: state.currentLocation.longitude,
      ),
      dropoff: RidePlace(
        name: dest.title,
        address: dest.fullAddress,
        lat: dest.lat,
        lng: dest.lng,
      ),
      distanceKm: route.distanceKm,
      durationMin: route.durationMin,
      suggestedFarePkr: state.fareBreakdown?.suggestedFare ?? state.proposedFare,
      proposedFarePkr: state.proposedFare,
      status: RideStatus.requested,
      paymentMethod: state.paymentMethod,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final useFirestore = ref.read(firebaseReadyProvider) && !auth.isDemoMode;
    var globalSim = false;
    if (useFirestore) {
      try {
        await ref.read(rideRepositoryProvider).createRide(ride);
        _listenToFirestoreRide(ride.id);
        globalSim = await _isGlobalDemoSimulatorOn();
      } catch (e) {
        state = state.copyWith(
          errorMessage: 'Ride saved locally (sync issue: $e)',
        );
      }
    }

    state = state.copyWith(
      activeRide: ride,
      stage: PassengerStage.waitingOffers,
      offers: const [],
      isSubmitting: false,
    );

    // Spawn 3 simulated offers at 3s, 6s, 9s when demo mode or global config/demo.simulator is ON.
    if (auth.isDemoMode || ref.read(demoSimulatorProvider) || globalSim) {
      _scheduleDemoOffers();
    }
  }

  void _listenToFirestoreRide(String rideId) {
    _rideSub?.cancel();
    _offersSub?.cancel();
    final repo = ref.read(rideRepositoryProvider);
    _rideSub = repo.watchRide(rideId).listen((ride) {
      if (ride != null) {
        state = state.copyWith(activeRide: ride);
      }
    });
    _offersSub = repo.watchOffers(rideId).listen((offers) {
      state = state.copyWith(offers: offers);
    });
  }

  void _scheduleDemoOffers() {
    _offerSimTimer?.cancel();
    Future.delayed(const Duration(seconds: 3), () {
      if (state.stage == PassengerStage.waitingOffers) {
        simulateIncomingOffer();
      }
    });
    Future.delayed(const Duration(seconds: 6), () {
      if (state.stage == PassengerStage.waitingOffers) {
        simulateIncomingOffer();
      }
    });
    Future.delayed(const Duration(seconds: 9), () {
      if (state.stage == PassengerStage.waitingOffers) {
        simulateIncomingOffer();
      }
    });
  }

  /// Generates a realistic counter-offer or exact-match offer from a demo driver.
  void simulateIncomingOffer() {
    final ride = state.activeRide;
    if (ride == null || state.nearbyDrivers.isEmpty) return;

    final usedIds = state.offers.map((o) => o.driverId).toSet();
    final available = state.nearbyDrivers
        .where((d) => !usedIds.contains(d.uid))
        .toList();
    final driver = available.isNotEmpty
        ? available.first
        : state.nearbyDrivers[state.offers.length % state.nearbyDrivers.length];

    final index = state.offers.length;
    final priceDelta = index == 0 ? 0.0 : (index == 1 ? 20.0 : -10.0);
    final price =
        (ride.proposedFarePkr + priceDelta).clamp(100.0, 50000.0);
    final eta = 2 + (index * 2) % 7;

    final offer = OfferModel(
      id: _uuid.v4(),
      rideId: ride.id,
      driverId: driver.uid,
      driverName: driver.name,
      driverPhone: driver.phone,
      driverVehicle: driver.vehicle.displayName,
      driverPlate: driver.vehicle.plateNumber,
      driverRating: driver.rating,
      price: price,
      etaMinutes: eta,
      createdAt: DateTime.now(),
    );

    final updatedRide = ride.status == RideStatus.requested
        ? ride.transitionTo(RideStatus.offered)
        : ride;

    state = state.copyWith(
      activeRide: updatedRide,
      offers: [...state.offers, offer],
    );
  }

  Future<void> acceptOffer(OfferModel offer) async {
    final ride = state.activeRide;
    if (ride == null) return;

    final auth = ref.read(authControllerProvider);
    final useFirestore = ref.read(firebaseReadyProvider) && !auth.isDemoMode;
    if (useFirestore) {
      try {
        await ref.read(rideRepositoryProvider).acceptOffer(
              rideId: ride.id,
              offer: offer,
            );
      } catch (_) {}
    }

    final accepted = ride.transitionTo(
      RideStatus.accepted,
      driverId: offer.driverId,
      driverName: offer.driverName,
      driverVehicle: offer.driverVehicle,
      driverPlate: offer.driverPlate,
      driverPhone: offer.driverPhone,
      driverRating: offer.driverRating,
      agreedFarePkr: offer.price,
    );

    final updatedOffers = state.offers
        .map(
          (o) => o.copyWith(
            status: o.id == offer.id ? OfferStatus.accepted : OfferStatus.declined,
          ),
        )
        .toList();

    final driverMatch = state.nearbyDrivers
        .where((d) => d.uid == offer.driverId)
        .toList();
    final startPos = driverMatch.isNotEmpty
        ? LatLng(driverMatch.first.location.lat, driverMatch.first.location.lng)
        : LatLng(
            state.currentLocation.latitude + 0.008,
            state.currentLocation.longitude + 0.006,
          );

    state = state.copyWith(
      activeRide: accepted,
      offers: updatedOffers,
      stage: PassengerStage.activeRide,
      trackedDriverPos: startPos,
    );

    _startDriverTrackingAnimation(startPos, state.currentLocation);
  }

  Future<void> declineOffer(OfferModel offer) async {
    final ride = state.activeRide;
    if (ride == null) return;

    final auth = ref.read(authControllerProvider);
    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).declineOffer(
              rideId: ride.id,
              offerId: offer.id,
            );
      } catch (_) {}
    }

    final updated = state.offers
        .map((o) => o.id == offer.id ? o.copyWith(status: OfferStatus.declined) : o)
        .toList();
    state = state.copyWith(offers: updated);
  }

  void _startDriverTrackingAnimation(LatLng start, LatLng pickup) {
    _trackingTimer?.cancel();
    _trackingStep = 0;
    const totalSteps = 14;
    _trackingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      final ride = state.activeRide;
      if (ride == null || ride.status.isTerminal) {
        timer.cancel();
        return;
      }
      _trackingStep++;
      final t = (_trackingStep / totalSteps).clamp(0.0, 1.0);
      final lat = start.latitude + (pickup.latitude - start.latitude) * t;
      final lng = start.longitude + (pickup.longitude - start.longitude) * t;
      state = state.copyWith(trackedDriverPos: LatLng(lat, lng));

      if (_trackingStep == 3 && ride.status == RideStatus.accepted) {
        state = state.copyWith(
          activeRide: ride.transitionTo(RideStatus.arriving),
        );
      } else if (_trackingStep == 9 && ride.status == RideStatus.arriving) {
        state = state.copyWith(
          activeRide: ride.transitionTo(RideStatus.inProgress),
        );
      } else if (_trackingStep >= totalSteps) {
        timer.cancel();
      }
    });
  }

  Future<void> completeActiveRideDemo() async {
    final ride = state.activeRide;
    if (ride == null) return;
    _trackingTimer?.cancel();
    var current = ride;
    if (current.status == RideStatus.accepted) {
      current = current.transitionTo(RideStatus.arriving);
    }
    if (current.status == RideStatus.arriving) {
      current = current.transitionTo(RideStatus.inProgress);
    }
    if (current.status == RideStatus.inProgress) {
      current = current.transitionTo(RideStatus.completed);
    }
    state = state.copyWith(activeRide: current);
  }

  Future<void> cancelRide(String reason) async {
    final ride = state.activeRide;
    final auth = ref.read(authControllerProvider);
    _trackingTimer?.cancel();
    _offerSimTimer?.cancel();
    _rideSub?.cancel();
    _offersSub?.cancel();

    if (ride != null && ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).cancelRide(
              rideId: ride.id,
              reason: reason,
              cancelledBy: auth.user?.uid ?? 'passenger',
            );
      } catch (_) {}
    }

    state = state.copyWith(
      stage: PassengerStage.idle,
      clearActiveRide: true,
      clearDestination: true,
      clearRoute: true,
      clearFareBreakdown: true,
      clearTrackedDriverPos: true,
      offers: const [],
    );
  }

  Future<void> triggerSos() async {
    final auth = ref.read(authControllerProvider);
    final ride = state.activeRide;
    final user = auth.user;
    if (user == null || ride == null) return;

    final event = SosEventModel(
      id: _uuid.v4(),
      rideId: ride.id,
      userId: user.uid,
      lat: state.currentLocation.latitude,
      lng: state.currentLocation.longitude,
      note: 'Emergency SOS triggered from passenger active ride screen.',
      createdAt: DateTime.now(),
    );

    if (ref.read(firebaseReadyProvider) && !auth.isDemoMode) {
      try {
        await ref.read(rideRepositoryProvider).createSosEvent(event);
      } catch (_) {}
    }
  }

  void finishAndReset() {
    _trackingTimer?.cancel();
    _rideSub?.cancel();
    _offersSub?.cancel();
    state = state.copyWith(
      stage: PassengerStage.idle,
      clearActiveRide: true,
      clearDestination: true,
      clearRoute: true,
      clearFareBreakdown: true,
      clearTrackedDriverPos: true,
      offers: const [],
    );
  }
}

final rideControllerProvider = NotifierProvider<RideController, RideFlowState>(
  RideController.new,
);
