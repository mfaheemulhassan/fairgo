import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../../core/widgets/fairgo_logo.dart';
import '../../rides/data/demo_seed_service.dart';
import '../../rides/domain/driver_model.dart';
import '../../rides/domain/fairgo_place_model.dart';
import '../../rides/domain/pricing_config.dart';
import '../../rides/presentation/widgets/destination_search_sheet.dart';

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  late List<DriverModel> _drivers;
  PricingConfig _pricing = const PricingConfig();

  @override
  void initState() {
    super.initState();
    final sample = DemoSeedService.buildSampleDrivers();
    _drivers = [
      sample[0].copyWith(
        verified: false,
        verificationStatus: VerificationStatus.pending,
      ),
      ...sample.skip(1),
    ];
  }

  void _setDriverStatus(int index, VerificationStatus status) {
    setState(() {
      _drivers[index] = _drivers[index].copyWith(
        verified: status == VerificationStatus.approved,
        verificationStatus: status,
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_drivers[index].name} marked ${status.name}.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const FairGoLogo(size: 24, showWordmark: true),
          actions: [
            TextButton.icon(
              onPressed: () => context.go('/passenger'),
              icon: const Icon(Icons.directions_car_rounded, size: 16),
              label: const Text('Passenger', style: TextStyle(fontSize: 12)),
            ),
            IconButton(
              onPressed: () => context.push('/profile'),
              icon: const Icon(Icons.person_rounded),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Drivers'),
              Tab(text: 'Places'),
              Tab(text: 'SOS / Rides'),
              Tab(text: 'Pricing'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Drivers approval
            ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _drivers.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final d = _drivers[i];
                final badgeColor = switch (d.verificationStatus) {
                  VerificationStatus.approved => AppColors.success,
                  VerificationStatus.rejected => AppColors.error,
                  VerificationStatus.pending => AppColors.warning,
                };
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${d.name} • ${d.vehicle.plateNumber}',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            Chip(
                              label: Text(
                                d.verificationStatus.name.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: badgeColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(d.vehicle.displayName, style: theme.textTheme.bodySmall),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _setDriverStatus(
                                  i,
                                  VerificationStatus.rejected,
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(color: AppColors.error),
                                ),
                                child: const Text('Reject'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _setDriverStatus(
                                  i,
                                  VerificationStatus.approved,
                                ),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 36),
                                ),
                                child: const Text('Approve'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Tab 2: Pending FairGo Places approval
            StreamBuilder<List<FairGoPlace>>(
              stream: ref.read(placesRepositoryProvider).watchPendingPlaces(),
              builder: (context, snapshot) {
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text('No pending user-submitted places right now.'),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = items[i];
                    return Card(
                      child: ListTile(
                        title: Text(p.name),
                        subtitle: Text('${p.category} • ${p.address}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Reject',
                              icon: const Icon(Icons.close_rounded, color: AppColors.error),
                              onPressed: () => ref
                                  .read(placesRepositoryProvider)
                                  .deletePlace(p.id),
                            ),
                            IconButton(
                              tooltip: 'Approve',
                              icon: const Icon(Icons.check_rounded, color: AppColors.success),
                              onPressed: () => ref
                                  .read(placesRepositoryProvider)
                                  .approvePlace(p.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // Tab 3: SOS & Live Rides Monitor
            ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: const [
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.sos,
                      child: Icon(Icons.shield_rounded, color: Colors.white),
                    ),
                    title: Text('SOS Alert • Demo Monitoring'),
                    subtitle: Text('No unresolved emergency events right now.'),
                  ),
                ),
                SizedBox(height: 10),
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.primaryContainer,
                      child: Icon(Icons.local_taxi_rounded, color: AppColors.primary),
                    ),
                    title: Text('Active Trips Overview'),
                    subtitle: Text('12 completed today • 98% on-time arrival'),
                  ),
                ),
              ],
            ),

            // Tab 3: Pricing Config
            ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(
                  'Base Fare: ${AppFormatters.pkr(_pricing.baseFarePkr)}',
                  style: theme.textTheme.titleMedium,
                ),
                Slider(
                  value: _pricing.baseFarePkr,
                  min: 40,
                  max: 250,
                  divisions: 21,
                  onChanged: (v) => setState(
                    () => _pricing = _pricing.copyWith(baseFarePkr: v),
                  ),
                ),
                Text(
                  'Per KM: ${AppFormatters.pkr(_pricing.perKmPkr)}',
                  style: theme.textTheme.titleMedium,
                ),
                Slider(
                  value: _pricing.perKmPkr,
                  min: 15,
                  max: 80,
                  divisions: 65,
                  onChanged: (v) => setState(
                    () => _pricing = _pricing.copyWith(perKmPkr: v),
                  ),
                ),
                Text(
                  'Per Minute: ${AppFormatters.pkr(_pricing.perMinPkr)}',
                  style: theme.textTheme.titleMedium,
                ),
                Slider(
                  value: _pricing.perMinPkr,
                  min: 1,
                  max: 15,
                  divisions: 14,
                  onChanged: (v) => setState(
                    () => _pricing = _pricing.copyWith(perMinPkr: v),
                  ),
                ),
                Text(
                  'Surge Multiplier: ${_pricing.surgeMultiplier.toStringAsFixed(1)}x',
                  style: theme.textTheme.titleMedium,
                ),
                Slider(
                  value: _pricing.surgeMultiplier,
                  min: 1.0,
                  max: 2.5,
                  divisions: 15,
                  onChanged: (v) => setState(
                    () => _pricing = _pricing.copyWith(surgeMultiplier: v),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FairGoButton(
                  label: 'Save Pricing Config',
                  icon: Icons.save_rounded,
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pricing config updated.')),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
