import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../../core/services/nominatim_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/state_views.dart';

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
    final items = await ref.read(nominatimServiceProvider).search(
          query,
          biasCenter: widget.biasCenter,
          currentCity: widget.currentCity,
          maxRadiusKm: 60.0,
          searchAllPakistan: _searchAllPakistan,
        );
    // Drop stale in-flight responses if user kept typing.
    if (!mounted || token != _requestToken) return;
    setState(() {
      _results = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final showingEmpty = _ctrl.text.trim().isEmpty;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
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
                  hintText: l10n.dropoffLocation,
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
                      'Search in all of Pakistan',
                      style: TextStyle(fontSize: 11),
                    ),
                    selected: _searchAllPakistan,
                    onSelected: (v) {
                      setState(() => _searchAllPakistan = v);
                      _runSearch(_ctrl.text);
                    },
                  ),
                  const Spacer(),
                  if (!_searchAllPakistan)
                    Text(
                      'Within 60 km',
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: _loading
                    ? ListView.separated(
                        itemCount: 4,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, _) => const SkeletonCard(height: 62),
                      )
                    : _results.isEmpty && (!showingEmpty || _recent.isEmpty)
                        ? EmptyStateView(
                            icon: Icons.location_off_outlined,
                            title: 'No nearby places found',
                            message: _searchAllPakistan
                                ? 'Try a landmark, sector (e.g. E-11, F-7 Markaz), or road name.'
                                : 'No matches within 60 km. Tap "Search in all of Pakistan" to widen.',
                            actionLabel: _searchAllPakistan
                                ? 'Show nearby'
                                : 'Search all Pakistan',
                            onAction: () {
                              setState(
                                () => _searchAllPakistan = !_searchAllPakistan,
                              );
                              _runSearch(_ctrl.text);
                            },
                          )
                        : ListView(
                            controller: scrollCtrl,
                            children: [
                              if (showingEmpty && _recent.isNotEmpty) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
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
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                child: Text(
                                  showingEmpty
                                      ? 'Nearby Places'
                                      : 'Suggestions (nearest first)',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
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
      title: Text(
        place.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        place.subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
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
