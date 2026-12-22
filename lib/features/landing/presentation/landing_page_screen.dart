import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_button.dart';
import '../../../core/widgets/fairgo_logo.dart';

/// Public landing page shown to logged-out visitors at `/`.
/// Responsive, fast, and mirrors a real super-app web storefront.
class LandingPageScreen extends ConsumerWidget {
  const LandingPageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Top Sticky Header
          SliverAppBar(
            pinned: true,
            backgroundColor: theme.colorScheme.surface.withValues(alpha: 0.96),
            title: const FairGoLogo(size: 30, showWordmark: true),
            actions: [
              TextButton(
                onPressed: () => context.go('/auth'),
                child: const Text(
                  'Sign In',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),

          // Hero Banner
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primaryDark,
                    AppColors.primary,
                    AppColors.primaryLight,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.6),
                      ),
                    ),
                    child: const Text(
                      'Pakistan’s Fair Mobility Super-App',
                      style: TextStyle(
                        color: AppColors.accentLight,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Fair rides,\nfair prices.',
                    style: TextStyle(
                      fontSize: 38,
                      height: 1.08,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -1.0,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Name your own fare for Bike, Auto, Car, Parcel Delivery, Cargo, and Intercity trips — zero hidden surge.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => context.go('/auth'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: AppColors.onAccentContainer,
                          ),
                          icon: const Icon(Icons.directions_car_rounded),
                          label: const Text('Get a Ride'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.go('/auth'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white70),
                          ),
                          child: const Text('Drive & Earn'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Services Showcase
          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Text('Our Services', style: theme.textTheme.titleLarge),
                const SizedBox(height: AppSpacing.sm),
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _ServiceChip(icon: Icons.two_wheeler_rounded, label: 'Bike'),
                    _ServiceChip(icon: Icons.electric_rickshaw_rounded, label: 'Auto'),
                    _ServiceChip(icon: Icons.directions_car_filled_rounded, label: 'Economy'),
                    _ServiceChip(icon: Icons.airline_seat_recline_extra_rounded, label: 'Comfort AC'),
                    _ServiceChip(icon: Icons.workspace_premium_rounded, label: 'Premium'),
                    _ServiceChip(icon: Icons.airport_shuttle_rounded, label: 'XL 6-Seater'),
                    _ServiceChip(icon: Icons.inventory_2_rounded, label: 'Parcel'),
                    _ServiceChip(icon: Icons.local_shipping_rounded, label: 'Cargo'),
                    _ServiceChip(icon: Icons.route_rounded, label: 'Intercity'),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // 3-Step Negotiation Explainer
                Text(
                  'How Fair Negotiation Works',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.sm),
                const _StepCard(
                  num: '1',
                  title: 'Set your fair price',
                  body: 'See the distance-based suggested fare and adjust it with +/- PKR 20.',
                ),
                const SizedBox(height: 8),
                const _StepCard(
                  num: '2',
                  title: 'Compare live driver offers',
                  body: 'Green / amber / red Fair Price Meter highlights the best deal by price, rating & ETA.',
                ),
                const SizedBox(height: 8),
                const _StepCard(
                  num: '3',
                  title: 'Ride safely with Trip PIN',
                  body: 'Verify your 4-digit PIN, track live GPS, chat in-app, and use SOS (15 / 1122) anytime.',
                ),
                const SizedBox(height: AppSpacing.xl),

                // Safety Callout
                Card(
                  color: AppColors.primaryContainer.withValues(alpha: 0.45),
                  child: const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(Icons.shield_rounded, color: AppColors.primary, size: 32),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Safety Built-In',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              Text(
                                'Verified drivers, Trip PIN handover, Share Trip link, and instant SOS alerts.',
                                style: TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Driver CTA
                FairGoButton(
                  label: 'Get Started Free',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => context.go('/auth'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => context.go('/install'),
                  icon: const Icon(Icons.install_mobile_rounded),
                  label: const Text('Install FairGo Free (PWA)'),
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: Text(
                    '© 2026 FairGo • Mobile Computing Project',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.num,
    required this.title,
    required this.body,
  });

  final String num;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppColors.accent,
          child: Text(
            num,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AppColors.onAccentContainer,
            ),
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(body, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}
