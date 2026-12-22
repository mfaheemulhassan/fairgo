import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fairgo_logo.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/profile_screen.dart';
import '../../offers/presentation/offers_tab_screen.dart';
import '../../rides/presentation/ride_controller.dart';
import '../../rides/presentation/ride_history_screen.dart';
import '../../rides/presentation/wallet_screen.dart';

/// Super-app Home Hub with 5-tab bottom navigation:
/// Home, Activity, Wallet, Offers, Account.
class HomeHubScreen extends ConsumerStatefulWidget {
  const HomeHubScreen({super.key});

  @override
  ConsumerState<HomeHubScreen> createState() => _HomeHubScreenState();
}

class _HomeHubScreenState extends ConsumerState<HomeHubScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeDashboardTab(onSwitchTab: (i) => setState(() => _tabIndex = i)),
      const RideHistoryScreen(),
      const WalletScreen(),
      const OffersTabScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded),
            label: 'Wallet',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_offer_outlined),
            selectedIcon: Icon(Icons.local_offer_rounded),
            label: 'Offers',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}

class _HomeDashboardTab extends ConsumerWidget {
  const _HomeDashboardTab({required this.onSwitchTab});
  final ValueChanged<int> onSwitchTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final auth = ref.watch(authControllerProvider);
    final activeRide = ref.watch(rideControllerProvider.select((s) => s.activeRide));
    final firstName = (auth.user?.name ?? 'Guest').split(' ').first;
    final isDark = theme.brightness == Brightness.dark;

    final services = [
      (icon: Icons.two_wheeler_rounded, label: 'Bike', route: '/passenger?vehicle=bike'),
      (icon: Icons.electric_rickshaw_rounded, label: 'Auto', route: '/passenger?vehicle=auto'),
      (icon: Icons.directions_car_filled_rounded, label: 'Economy', route: '/passenger?vehicle=economy'),
      (icon: Icons.airline_seat_recline_extra_rounded, label: 'Comfort', route: '/passenger?vehicle=comfort'),
      (icon: Icons.workspace_premium_rounded, label: 'Premium', route: '/passenger?vehicle=premium'),
      (icon: Icons.airport_shuttle_rounded, label: 'XL 6-Seat', route: '/passenger?vehicle=xl'),
      (icon: Icons.inventory_2_rounded, label: 'Parcel', route: '/delivery'),
      (icon: Icons.local_shipping_rounded, label: 'Cargo', route: '/delivery'),
      (icon: Icons.route_rounded, label: 'Intercity', route: '/intercity'),
      (icon: Icons.schedule_rounded, label: 'Schedule', route: '/passenger?vehicle=economy'),
    ];

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Top Header
          Row(
            children: [
              const FairGoLogo(size: 32, showWordmark: true),
              const Spacer(),
              if (auth.user?.isAdmin ?? false)
                TextButton(
                  onPressed: () => context.go('/admin'),
                  child: const Text('Admin'),
                ),
              IconButton(
                tooltip: 'Toggle theme',
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                icon: Icon(
                  isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Language',
                onPressed: () => ref.read(localeProvider.notifier).toggle(),
                icon: const Icon(Icons.translate_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Assalam-o-Alaikum, $firstName 👋',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Where would you like to go today?',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),

          // Live Active Ride Banner
          if (activeRide != null && activeRide.status.isActive) ...[
            InkWell(
              onTap: () => context.push('/passenger'),
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_taxi_rounded, color: AppColors.accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Active ride to ${activeRide.dropoff.name} • Tap to track',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: Colors.white),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],

          // Where To Search Pill
          InkWell(
            onTap: () => context.push('/passenger'),
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                border: Border.all(color: theme.colorScheme.outline),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Where to?',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Fair Price',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.onAccentContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Service Grid (10 Services!)
          Text('Services', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: services.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 0.88,
            ),
            itemBuilder: (context, i) {
              final s = services[i];
              return InkWell(
                onTap: () => context.push(s.route),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withValues(alpha: 0.65),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          s.icon,
                          size: 20,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),

          // Saved Places Quick Access
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/places'),
                  icon: const Icon(Icons.home_rounded, size: 18),
                  label: const Text('Home'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => context.push('/places'),
                  icon: const Icon(Icons.work_rounded, size: 18),
                  label: const Text('Work'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Promo Carousel
          SizedBox(
            height: 106,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _PromoCard(
                  code: 'FAIR20',
                  title: '20% Off Your Ride',
                  subtitle: 'Up to PKR 150 off city rides',
                  color: AppColors.primary,
                  onTap: () => onSwitchTab(3),
                ),
                const SizedBox(width: 10),
                _PromoCard(
                  code: 'UNI50',
                  title: 'Student Special',
                  subtitle: '50% off up to PKR 200',
                  color: AppColors.accentDark,
                  onTap: () => onSwitchTab(3),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Safety Tips Card
          const Card(
            child: ListTile(
              leading: Icon(Icons.shield_rounded, color: AppColors.primary),
              title: Text('Safety Reminder', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                'Always verify your 4-digit Trip PIN and match the car plate before boarding.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final String code;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Container(
        width: 245,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                code,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
