import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/services/nominatim_service.dart';
import '../domain/fairgo_place_model.dart';

class PlacesRepository {
  PlacesRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _places =>
      _firestore.collection('places');

  /// Prefix search on approved FairGo Places in Firestore (limit 8).
  Future<List<PlaceSuggestion>> searchApproved(
    String query, {
    required LatLng biasCenter,
    double maxRadiusKm = 60.0,
  }) async {
    final prefix = query.trim().toLowerCase();
    if (prefix.isEmpty) return const [];
    try {
      final snap = await _places
          .where('status', isEqualTo: 'approved')
          .where('nameLower', isGreaterThanOrEqualTo: prefix)
          .where('nameLower', isLessThan: '$prefix\uf8ff')
          .limit(8)
          .get();

      final items = snap.docs.map((d) {
        final p = FairGoPlace.fromMap(d.data(), d.id);
        return PlaceSuggestion(
          title: p.name,
          subtitle: p.address.isNotEmpty ? p.address : p.category,
          lat: p.lat,
          lng: p.lng,
        );
      }).toList();

      return LocationSearchHelper.rankFilterAndDedupe(
        raw: items,
        biasCenter: biasCenter,
        maxRadiusKm: maxRadiusKm,
      );
    } catch (_) {
      return const [];
    }
  }

  Future<void> createPendingPlace(FairGoPlace place) async {
    await _places.doc(place.id).set(place.toMap());
  }

  Stream<List<FairGoPlace>> watchPendingPlaces({int limit = 40}) {
    return _places
        .where('status', isEqualTo: 'pending')
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => FairGoPlace.fromMap(d.data(), d.id))
              .toList(),
        );
  }

  Future<void> approvePlace(String id) async {
    await _places.doc(id).update({'status': 'approved'});
  }

  Future<void> deletePlace(String id) async {
    await _places.doc(id).delete();
  }
}
