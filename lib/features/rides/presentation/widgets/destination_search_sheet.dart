import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/nominatim_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/geohash.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../data/places_repository.dart';
import '../../domain/fairgo_place_model.dart';

final placesRepositoryProvider = Provider<PlacesRepository>(
  (ref) => PlacesRepository(),
);

class DestinationSearchSheet extends ConsumerStatefulWidget {
  const DestinationSearchSheet({
    required this.biasCenter,
    required this.onSelect,
    this.currentCity,
    super.key,
  });

  final LatLng biasCenter;
  final String? currentCity;
  final ValueChanged<PlaceSuggestion> onSelect;

  @override
  ConsumerState<DestinationSearchSheet> createState() =>
      _DestinationSearchSheetState();
}

class _DestinationSearchSheetState
    extends ConsumerState<DestinationSearchSheet> {
  static const _recentKey = 'fairgo_recent_searches';
  static const _uuid = Uuid();
  final _ctrl = TextEditingController();
  Timer? _debounce;
  int _requestToken = 0;
  bool _searchAllPakistan = false;
  bool _loading = false;
  List<PlaceSuggestion> _results = const [];
  List<PlaceSuggestion> _recent = const [];

  @override
  void initState() {
    super.initState();
    _loadRecent();
    _runSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recentKey);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List<dynamic>)
          .map((e) => PlaceSuggestion.fromJson(e as Map<String, dynamic>))
          .toList();
      if (mounted) setState(() => _recent = list);
    } catch (_) {}
  }

  Future<void> _saveRecent(PlaceSuggestion place) async {
    try {
      final next = [
        place,
        ..._recent.where((p) => p.title.toLowerCase() != place.title.toLowerCase()),
      ].take(5).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recentKey,
        jsonEncode(next.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _runSearch(value);
    });
  }

  Future<void> _runSearch(String query) async {
    final token = ++_requestToken;
    if (mounted) setState(() => _loading = true);

    final trimmed = query.trim();
    // (a) Approved FairGo Places in Firestore (limit 8) + (b) Photon/Nominatim in parallel
    final batches = await Future.wait([
      trimmed.isNotEmpty && ref.read(firebaseReadyProvider)
          ? ref.read(placesRepositoryProvider).searchApproved(
                trimmed,
                biasCenter: widget.biasCenter,
              )
          : Future.value(const <PlaceSuggestion>[]),
      ref.read(nominatimServiceProvider).search(
            trimmed,
            biasCenter: widget.biasCenter,
            currentCity: widget.currentCity,
            maxRadiusKm: 60.0,
            searchAllPakistan: _searchAllPakistan,
          ),
    ]);

    if (!mounted || token != _requestToken) return;
    final merged = LocationSearchHelper.rankFilterAndDedupe(
      raw: [...batches[0], ...batches[1]],
      biasCenter: widget.biasCenter,
      searchAllPakistan: true,
    );
    setState(() {
      _results = merged;
      _loading = false;
    });
  }

  Future<void> _openAddPlaceDialog() async {
    final nameCtrl = TextEditingController(text: _ctrl.text.trim());
    var category = 'shop';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Missing Place'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Place name',
                  hintText: 'e.g. Punjab Cash & Carry E-11',
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: const [
                  DropdownMenuItem(value: 'shop', child: Text('Shop / Mart')),
                  DropdownMenuItem(value: 'amenity', child: Text('Restaurant / Clinic')),
                  DropdownMenuItem(value: 'hostel', child: Text('Hostel / Hotel')),
                  DropdownMenuItem(value: 'office', child: Text('Office / Building')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (v) {
                  if (v != null) setLocal(() => category = v);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'Saves near (${widget.biasCenter.latitude.toStringAsFixed(4)}, ${widget.biasCenter.longitude.toStringAsFixed(4)}) as pending for admin approval. You can use it right now.',
                style: Theme.of(context).textTheme.bodySmall,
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
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
              child: const Text('Use & Save'),
            ),
          ],
        ),
      ),
    );
    final name = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (ok != true || name.isEmpty || !mounted) return;

    final auth = ref.read(authControllerProvider);
    final suggestion = PlaceSuggestion(
      title: name,
      subtitle: '${widget.currentCity ?? 'Islamabad'} ($category)',
      lat: widget.biasCenter.latitude + 0.008,
      lng: widget.biasCenter.longitude + 0.006,
      distanceKm: 1.0,
    );

    if (ref.read(firebaseReadyProvider) && auth.user != null && !auth.isDemoMode) {
      try {
        await ref.read(placesRepositoryProvider).createPendingPlace(
              FairGoPlace(
                id: _uuid.v4(),
                name: name,
                nameLower: name.toLowerCase(),
                category: category,
                lat: suggestion.lat,
                lng: suggestion.lng,
                geohash: GeohashHelper.encode(suggestion.lat, suggestion.lng),
                address: suggestion.subtitle,
                source: 'user',
                status: 'pending',
                createdBy: auth.user!.uid,
                createdAt: DateTime.now(),
              ),
            );
      } catch (_) {}
    }

    await _saveRecent(suggestion);
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onSelect(suggestion);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showingEmpty = _ctrl.text.trim().isEmpty;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, scrollCtrl) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.md,
            right: AppSpacing.md,
            top: AppSpacing.sm,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: 'Search destination, sector, shop...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _ctrl.clear();
                            _runSearch('');
                          },
                          icon: const Icon(Icons.close_rounded),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  FilterChip(
                    avatar: const Icon(Icons.public_rounded, size: 15),
                    label: const Text(
                      'All Pakistan',
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: _searchAllPakistan,
                    onSelected: (v) {
                      setState(() => _searchAllPakistan = v);
                      _runSearch(_ctrl.text);
                    },
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _openAddPlaceDialog,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 16),
                    label: const Text('Add place', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              Expanded(
                child: _loading
                    ? ListView.separated(
                        itemCount: 4,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, _) => const SkeletonCard(height: 62),
                      )
                    : _results.isEmpty
                        ? EmptyStateView(
                            icon: Icons.add_location_alt_outlined,
                            title: "Can't find it?",
                            message: 'Pick on map and name it — use it right away for your ride.',
                            actionLabel: 'Add this place',
                            onAction: _openAddPlaceDialog,
                          )
                        : ListView(
                            controller: scrollCtrl,
                            children: [
                              if (showingEmpty && _recent.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Text(
                                    'Recent Searches',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                ..._recent.map(
                                  (place) => _PlaceTile(
                                    place: place,
                                    icon: Icons.history_rounded,
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      widget.onSelect(place);
                                    },
                                  ),
                                ),
                                const Divider(),
                              ],
                              ..._results.map(
                                (place) => _PlaceTile(
                                  place: place,
                                  icon: Icons.place_rounded,
                                  onTap: () async {
                                    await _saveRecent(place);
                                    if (!context.mounted) return;
                                    Navigator.of(context).pop();
                                    widget.onSelect(place);
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: _openAddPlaceDialog,
                                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                                label: const Text("Can't find it? Add this place"),
                              ),
                            ],
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.place,
    required this.icon,
    required this.onTap,
  });

  final PlaceSuggestion place;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(place.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(place.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: place.distanceKm != null
          ? Text(
              AppFormatters.distanceKm(place.distanceKm!),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            )
          : null,
      onTap: onTap,
    );
  }
}
