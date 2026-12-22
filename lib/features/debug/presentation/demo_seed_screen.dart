import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../rides/data/demo_seed_service.dart';
import '../../rides/domain/pricing_config.dart';

class DemoSeedScreen extends ConsumerStatefulWidget {
  const DemoSeedScreen({super.key});

  @override
  ConsumerState<DemoSeedScreen> createState() => _DemoSeedScreenState();
}

class _DemoSeedScreenState extends ConsumerState<DemoSeedScreen> {
  bool _seeding = false;
  String? _status;
  double _testKm = 6.5;
  double _testMin = 18;

  Future<void> _seedFirestore() async {
    setState(() {
      _seeding = true;
      _status = null;
    });
    try {
      final count = await DemoSeedService.seedFirestore(
        FirebaseFirestore.instance,
      );
      setState(() {
        _seeding = false;
        _status = 'Seeded $count demo drivers + pricing config to Firestore.';
      });
    } catch (e) {
      setState(() {
        _seeding = false;
        _status =
            'Could not write to Firestore (expected under strict rules where drivers cannot self-verify). Use Firebase Console/Admin SDK or Demo Mode: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final firebaseReady = ref.watch(firebaseReadyProvider);
    final sampleDrivers = DemoSeedService.buildSampleDrivers();
    final breakdown = PricingCalculator.calculate(
      distanceKm: _testKm,
      durationMin: _testMin,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Demo Data & Debug')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Card(
            child: ListTile(
              leading: Icon(
                firebaseReady ? Icons.cloud_done_rounded : Icons.cloud_off,
                color: firebaseReady ? AppColors.success : AppColors.warning,
              ),
              title: Text(
                firebaseReady ? 'Firebase Initialized' : 'Firebase Offline',
              ),
              subtitle: const Text('Project: mobile-computing-b047c'),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.smart_toy_outlined, color: AppColors.accentDark),
              title: const Text('Demo Simulator (SIMULATED)'),
              subtitle: const Text(
                'Spawns 3 simulated offers (2s, 4s, 6s) and auto-tracks accepted trips.',
              ),
              value: ref.watch(demoSimulatorProvider),
              onChanged: (v) async {
                ref.read(demoSimulatorProvider.notifier).toggle(v);
                try {
                  await FirebaseFirestore.instance
                      .collection('config')
                      .doc('demo')
                      .set({'simulator': v});
                  if (mounted) {
                    setState(
                      () => _status =
                          'Global config/demo.simulator set to $v for all phones.',
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    setState(
                      () => _status = 'Local toggle updated (admin required for global): $e',
                    );
                  }
                }
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FairGoButton(
            label: 'Seed Demo Drivers & Pricing Config',
            icon: Icons.dataset_rounded,
            isLoading: _seeding,
            onPressed: _seedFirestore,
          ),
          if (_status != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _status!,
              style: theme.textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Pricing Calculator Sandbox', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Distance: ${_testKm.toStringAsFixed(1)} km'),
                  Slider(
                    value: _testKm,
                    min: 1,
                    max: 30,
                    onChanged: (v) => setState(() => _testKm = v),
                  ),
                  Text('Duration: ${_testMin.round()} min'),
                  Slider(
                    value: _testMin,
                    min: 3,
                    max: 90,
                    onChanged: (v) => setState(() => _testMin = v),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Suggested Fair Fare'),
                      Text(
                        AppFormatters.pkr(breakdown.suggestedFare),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Sample Drivers (${sampleDrivers.length})',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          ...sampleDrivers.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primaryContainer,
                    child: Icon(
                      Icons.directions_car_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text('${d.name} • ★ ${d.rating}'),
                  subtitle: Text(
                    '${d.vehicle.displayName} (${d.vehicle.plateNumber})',
                  ),
                  trailing: Text(
                    d.geohash.substring(0, 6),
                    style: theme.textTheme.bodySmall,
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
