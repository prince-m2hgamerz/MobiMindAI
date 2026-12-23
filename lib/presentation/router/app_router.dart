import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/about_screen.dart';
import '../screens/account_screen.dart';
import '../screens/chat_history_screen.dart';
import '../screens/chat_screen.dart';
import '../screens/device_compatibility_screen.dart';
import '../screens/discover_screen.dart';
import '../screens/download_manager_screen.dart';
import '../screens/home_screen.dart';
import '../screens/installed_models_screen.dart';
import '../screens/model_details_screen.dart';
import '../screens/model_discovery_screen.dart';
import '../screens/not_found_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/privacy_policy_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/sign_in_screen.dart';
import '../screens/splash_screen.dart';
import '../widgets/app_shell.dart';

/// App routes:
///
/// Entry: `/` (splash), `/onboarding`, `/sign-in`
/// Tabs: `/chat`, `/history`, `/models`, `/discover`, `/settings`
/// Detail: `/chat/:id`, `/models/:id`, `/downloads`, `/installed`,
///         `/compatibility`, `/account`, `/about`, `/privacy`
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashRouteScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/chat',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/history',
                builder: (context, state) => const ChatHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/models',
                builder: (context, state) => const ModelDiscoveryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/discover',
                builder: (context, state) => const DiscoverScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) =>
            ChatScreen(conversationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/models/:id',
        builder: (context, state) =>
            ModelDetailsScreen(modelId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/downloads',
        builder: (context, state) => const DownloadManagerScreen(),
      ),
      GoRoute(
        path: '/installed',
        builder: (context, state) => const InstalledModelsScreen(),
      ),
      GoRoute(
        path: '/compatibility',
        builder: (context, state) => const DeviceCompatibilityScreen(),
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: '/about',
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
    ],
    errorBuilder: (context, state) =>
        NotFoundScreen(location: state.uri.toString()),
  );
  ref.onDispose(router.dispose);
  return router;
});
