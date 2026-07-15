import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_page.dart';
import '../features/beans/beans_page.dart';
import '../features/brew/brew_timer_page.dart';
import '../features/brew/feedback_page.dart';
import '../features/brew/new_brew_page.dart';
import '../features/brew/recipe_page.dart';
import '../features/dashboard/dashboard_page.dart';
import '../features/history/history_page.dart';
import '../features/legal/legal_page.dart';
import '../features/preferences/preferences_page.dart';
import '../features/settings/settings_page.dart';
import '../state/app_controller.dart';
import 'app_shell.dart';

GoRouter createAppRouter(AppController controller) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: controller,
    redirect: (context, state) {
      final onAuthPage = state.matchedLocation == '/auth';
      final publicPage =
          onAuthPage ||
          state.matchedLocation == '/privacy' ||
          state.matchedLocation == '/terms';
      if (!controller.isAuthenticated) return publicPage ? null : '/auth';
      if (onAuthPage) return '/';
      return null;
    },
    errorBuilder: (context, state) => _RouteErrorPage(error: state.error),
    routes: [
      GoRoute(path: '/auth', builder: (context, state) => const AuthPage()),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const LegalPage.privacy(),
      ),
      GoRoute(
        path: '/terms',
        builder: (context, state) => const LegalPage.terms(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const DashboardPage(),
          ),
          GoRoute(
            path: '/beans',
            builder: (context, state) => const BeansPage(),
          ),
          GoRoute(
            path: '/preferences',
            builder: (context, state) => const PreferencesPage(),
          ),
          GoRoute(
            path: '/history',
            builder: (context, state) => const HistoryPage(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsPage(),
          ),
        ],
      ),
      GoRoute(
        path: '/brew/new',
        builder: (context, state) => const NewBrewPage(),
      ),
      GoRoute(
        path: '/brew/:requestId/timer',
        builder: (context, state) =>
            BrewTimerPage(requestId: state.pathParameters['requestId']!),
      ),
      GoRoute(
        path: '/brew/:requestId/feedback',
        builder: (context, state) =>
            FeedbackPage(requestId: state.pathParameters['requestId']!),
      ),
      GoRoute(
        path: '/brew/:requestId',
        builder: (context, state) =>
            RecipePage(requestId: state.pathParameters['requestId']!),
      ),
    ],
  );
}

class _RouteErrorPage extends StatelessWidget {
  const _RouteErrorPage({this.error});

  final Exception? error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('페이지 오류')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.route_outlined, size: 52),
              const SizedBox(height: 16),
              const Text('요청한 페이지를 열 수 없습니다.'),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error.toString(), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('홈으로 이동'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
