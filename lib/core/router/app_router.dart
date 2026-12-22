import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/about/presentation/about_screen.dart';
import '../../features/admin/presentation/admin_home_screen.dart'
    deferred as admin_lib;
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/profile_screen.dart';
import '../../features/auth/presentation/role_selection_screen.dart';
import '../../features/chat/presentation/ride_chat_screen.dart';
import '../../features/debug/presentation/demo_seed_screen.dart';
import '../../features/delivery/presentation/delivery_screen.dart';
import '../../features/driver/presentation/driver_earnings_screen.dart'
    deferred as earnings_lib;
import '../../features/driver/presentation/driver_home_screen.dart';
import '../../features/driver/presentation/driver_onboarding_screen.dart';
import '../../features/home/presentation/home_hub_screen.dart';
import '../../features/install/presentation/install_page_screen.dart';
import '../../features/intercity/presentation/intercity_screen.dart';
import '../../features/landing/presentation/landing_page_screen.dart';
import '../../features/offers/presentation/offers_tab_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/rides/presentation/passenger_home_screen.dart';
import '../../features/rides/presentation/ride_history_screen.dart';
import '../../features/rides/presentation/saved_places_screen.dart';
import '../../features/rides/presentation/wallet_screen.dart';
import '../widgets/state_views.dart';

/// Lazy-loads deferred web bundles (admin console, earnings charts) so the
/// initial Chrome/web payload stays slim.
class _DeferredWidget extends StatelessWidget {
  const _DeferredWidget({required this.loader, required this.builder});

  final Future<void> Function() loader;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: loader(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          return builder(context);
        }
        return const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SkeletonCard(height: 110),
                SizedBox(height: 12),
                SkeletonCard(height: 80),
              ],
            ),
          ),
        );
      },
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final path = state.uri.path;
      final auth = ref.read(authControllerProvider);
      if (path == '/admin' && !(auth.user?.isAdmin ?? false)) {
        return auth.isAuthenticated ? '/home' : '/auth';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) {
          final auth = ref.read(authControllerProvider);
          if (auth.isAuthenticated) {
            if (auth.user!.isAdmin) return const SplashScreen();
            return const HomeHubScreen();
          }
          return const LandingPageScreen();
        },
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeHubScreen(),
      ),
      GoRoute(
        path: '/delivery',
        builder: (context, state) => const DeliveryScreen(),
      ),
      GoRoute(
        path: '/intercity',
        builder: (context, state) => const IntercityScreen(),
      ),
      GoRoute(
        path: '/install',
        builder: (context, state) => const InstallPageScreen(),
      ),
      GoRoute(
        path: '/offers',
        builder: (context, state) => const OffersTabScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/role',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/passenger',
        builder: (context, state) => const PassengerHomeScreen(),
      ),
      GoRoute(
        path: '/driver',
        builder: (context, state) => const DriverHomeScreen(),
      ),
      GoRoute(
        path: '/driver/onboarding',
        builder: (context, state) => const DriverOnboardingScreen(),
      ),
      GoRoute(
        path: '/driver/earnings',
        builder: (context, state) => _DeferredWidget(
          loader: earnings_lib.loadLibrary,
          builder: (_) => earnings_lib.DriverEarningsScreen(),
        ),
      ),
      GoRoute(
        path: '/chat/:rideId',
        builder: (context, state) => RideChatScreen(
          rideId: state.pathParameters['rideId'] ?? 'demo',
        ),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const RideHistoryScreen(),
      ),
      GoRoute(
        path: '/wallet',
        builder: (context, state) => const WalletScreen(),
      ),
      GoRoute(
        path: '/places',
        builder: (context, state) => const SavedPlacesScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => _DeferredWidget(
          loader: admin_lib.loadLibrary,
          builder: (_) => admin_lib.AdminHomeScreen(),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/debug',
        builder: (context, state) => const DemoSeedScreen(),
      ),
    ],
  );
});
