import 'package:fairgo/features/rides/domain/ride_model.dart';
import 'package:flutter_test/flutter_test.dart';

RideModel _sampleRide(RideStatus status) {
  return RideModel(
    id: 'ride-1',
    passengerId: 'p-1',
    passengerName: 'Ali Khan',
    pickup: const RidePlace(
      name: 'Gulberg III',
      address: 'Gulberg III, Lahore',
      lat: 31.5204,
      lng: 74.3587,
    ),
    dropoff: const RidePlace(
      name: 'Liberty Market',
      address: 'Liberty Market, Lahore',
      lat: 31.5112,
      lng: 74.3435,
    ),
    distanceKm: 3.2,
    durationMin: 11,
    suggestedFarePkr: 210,
    proposedFarePkr: 210,
    status: status,
  );
}

void main() {
  group('RideStatus state machine', () {
    test('allows full happy-path lifecycle', () {
      var ride = _sampleRide(RideStatus.requested);
      ride = ride.transitionTo(RideStatus.offered);
      expect(ride.status, RideStatus.offered);

      ride = ride.transitionTo(
        RideStatus.accepted,
        driverId: 'd-1',
        agreedFarePkr: 220,
      );
      expect(ride.status, RideStatus.accepted);
      expect(ride.driverId, 'd-1');
      expect(ride.agreedFarePkr, 220);

      ride = ride.transitionTo(RideStatus.arriving);
      expect(ride.status, RideStatus.arriving);

      ride = ride.transitionTo(RideStatus.inProgress);
      expect(ride.status, RideStatus.inProgress);

      ride = ride.transitionTo(RideStatus.completed);
      expect(ride.status, RideStatus.completed);
      expect(ride.status.isTerminal, isTrue);
    });

    test('rejects skipping straight from requested to completed', () {
      final ride = _sampleRide(RideStatus.requested);
      expect(
        () => ride.transitionTo(RideStatus.completed),
        throwsA(isA<InvalidRideTransitionException>()),
      );
    });

    test('allows cancellation from any active state', () {
      for (final status in [
        RideStatus.requested,
        RideStatus.offered,
        RideStatus.accepted,
        RideStatus.arriving,
        RideStatus.inProgress,
      ]) {
        final ride = _sampleRide(status).transitionTo(
          RideStatus.cancelled,
          cancelReason: 'Changed plans',
          cancelledBy: 'p-1',
        );
        expect(ride.status, RideStatus.cancelled);
        expect(ride.cancelReason, 'Changed plans');
      }
    });

    test('rejects transitions out of terminal states', () {
      final completed = _sampleRide(RideStatus.completed);
      final cancelled = _sampleRide(RideStatus.cancelled);

      expect(
        () => completed.transitionTo(RideStatus.cancelled),
        throwsA(isA<InvalidRideTransitionException>()),
      );
      expect(
        () => cancelled.transitionTo(RideStatus.accepted),
        throwsA(isA<InvalidRideTransitionException>()),
      );
    });
  });
}
