import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/account_form_screen.dart';
import '../../features/accounts/presentation/account_list_screen.dart';
import '../../features/categories/presentation/category_form_screen.dart';
import '../../features/categories/presentation/category_list_screen.dart';
import '../../features/categories/presentation/tag_management_screen.dart';
import '../../features/dashboard/presentation/placeholder_screen.dart';
import '../../features/onboarding/presentation/create_profile_screen.dart';
import '../../features/onboarding/presentation/pin_setup_screen.dart';
import '../../features/onboarding/presentation/pin_unlock_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/welcome_screen.dart';
import '../../features/profile/presentation/auth_provider.dart';
import '../../features/profile/presentation/auth_state.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/transactions/presentation/transaction_detail_screen.dart';
import '../../features/transactions/presentation/transaction_form_screen.dart';
import '../../features/transactions/presentation/transaction_list_screen.dart';
import '../../features/workspace/presentation/create_workspace_screen.dart';

class Routes {
  Routes._();
  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String createProfile = '/profile/create';
  static const String pinSetup = '/pin-setup';
  static const String pinUnlock = '/pin-unlock';
  static const String createWorkspace = '/workspace/create';
  static const String home = '/home';
  static const String transactions = '/transactions';
  static const String transactionNew = '/transactions/new';
  static const String budget = '/budget';
  static const String reports = '/reports';
  static const String profile = '/profile';
  static const String accounts = '/accounts';
  static const String accountNew = '/accounts/new';
  static const String categories = '/categories';
  static const String categoryNew = '/categories/new';
  static const String tags = '/tags';
}

const _mainAppRoutes = <String>[
  Routes.home,
  Routes.transactions,
  Routes.transactionNew,
  Routes.budget,
  Routes.reports,
  Routes.profile,
  Routes.accounts,
  Routes.categories,
  Routes.tags,
];

/// Router yang reaktif terhadap perubahan auth state.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final location = state.matchedLocation;

      if (authAsync.isLoading || authAsync.hasError) {
        return location == Routes.splash ? null : Routes.splash;
      }

      final auth = authAsync.requireValue;

      return switch (auth) {
        AuthLoading() => Routes.splash,
        AuthNeedsOnboarding() => _allowed(location, const [
            Routes.welcome,
            Routes.createProfile,
            Routes.pinSetup,
          ])
              ? null
              : Routes.welcome,
        AuthNeedsPin() => location == Routes.pinUnlock ? null : Routes.pinUnlock,
        AuthNeedsWorkspace() =>
          location == Routes.createWorkspace ? null : Routes.createWorkspace,
        AuthReady() => _isMainAppRoute(location) ? null : Routes.home,
      };
    },
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: Routes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: Routes.createProfile,
        builder: (context, state) => const CreateProfileScreen(),
      ),
      GoRoute(
        path: Routes.pinSetup,
        builder: (context, state) {
          final extra = state.extra;
          String displayName = state.uri.queryParameters['name'] ?? '';
          String pin = state.uri.queryParameters['pin'] ?? '';
          if (extra is Map) {
            displayName = (extra['displayName'] as String?) ?? displayName;
            pin = (extra['pin'] as String?) ?? pin;
          } else if (extra is String && displayName.isEmpty) {
            displayName = extra;
          }
          return PinSetupScreen(
            displayName: displayName,
            pin: pin,
          );
        },
      ),
      GoRoute(
        path: Routes.pinUnlock,
        builder: (context, state) => const PinUnlockScreen(),
      ),
      GoRoute(
        path: Routes.createWorkspace,
        builder: (context, state) => const CreateWorkspaceScreen(),
      ),
      GoRoute(
        path: Routes.accounts,
        builder: (_, __) => const AccountListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, __) => const AccountFormScreen(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (_, state) =>
                AccountFormScreen(accountId: state.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: Routes.categories,
        builder: (_, __) => const CategoryListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) => CategoryFormScreen(
              initialType: state.uri.queryParameters['type'],
            ),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (_, state) =>
                CategoryFormScreen(categoryId: state.pathParameters['id']),
          ),
        ],
      ),
      GoRoute(
        path: Routes.tags,
        builder: (_, __) => const TagManagementScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Home',
                  icon: Icons.home,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (_, __) => const TransactionListScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (_, state) => TransactionFormScreen(
                      refundFrom: state.uri.queryParameters['refundFrom'],
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => TransactionDetailScreen(
                      id: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.budget,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Anggaran',
                  icon: Icons.pie_chart,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.reports,
                builder: (context, state) => const PlaceholderScreen(
                  title: 'Laporan',
                  icon: Icons.bar_chart,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

bool _allowed(String location, List<String> allowedRoutes) {
  return allowedRoutes.contains(location);
}

bool _isMainAppRoute(String location) {
  if (_mainAppRoutes.contains(location)) return true;
  if (location.startsWith('/accounts/')) return true;
  if (location.startsWith('/categories/')) return true;
  if (location.startsWith('/transactions/')) return true;
  return false;
}

class _RouterRefreshNotifier extends ChangeNotifier {
  bool _disposed = false;

  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue<AuthState>>(
      authStateProvider,
      (_, __) => _scheduleNotify(),
    );
  }

  void _scheduleNotify() {
    if (_disposed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) {
        notifyListeners();
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onTap,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Anggaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}