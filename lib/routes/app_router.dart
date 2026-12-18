import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../models/curated_link.dart';
import '../views/splash_screen.dart';
import '../views/onboarding_page.dart';
import '../views/home_page.dart';
import '../views/login_page.dart';
import '../views/add_link_page.dart';
import '../views/link_detail_page.dart';
import '../views/map_explore_page.dart';
import '../views/profile_page.dart';

class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/add',
        builder: (context, state) {
          final link = state.extra as CuratedLink?;
          return AddLinkPage(linkToEdit: link);
        },
      ),
      GoRoute(
        path: '/detail',
        builder: (context, state) {
          final link = state.extra as CuratedLink;
          return LinkDetailPage(link: link);
        },
      ),
      GoRoute(
        path: '/map',
        builder: (context, state) {
          final extra = state.extra;
          LatLng? targetLatLng;
          String? targetTitle;
          if (extra is Map<String, dynamic>) {
            targetLatLng = extra['latLng'] as LatLng?;
            targetTitle = extra['title'] as String?;
          }
          return MapExplorePage(targetLatLng: targetLatLng, targetTitle: targetTitle);
        },
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfilePage(),
      ),
    ],
  );
}
