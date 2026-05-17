import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../shared/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../shared/widgets/main_layout.dart';

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final status = authProvider.status;
      final location = state.matchedLocation;

      // Mientras verifica sesión, mostrar splash
      if (status == AuthStatus.initial) {
        return '/splash';
      }

      final isAuth = status == AuthStatus.authenticated;
      final isAuthRoute = location == '/login' || location == '/register';
      final isSplash = location == '/splash';

      // Si ya verificó y está autenticado
      if (isAuth && (isAuthRoute || isSplash)) return '/dashboard';

      // Si ya verificó y no está autenticado
      if (!isAuth && !isAuthRoute) return '/login';

      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => MainLayout(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, __) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/reportar',
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('Reportar — próximamente')),
            ),
          ),
          GoRoute(
            path: '/reportes',
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('Reportes — próximamente')),
            ),
          ),
          GoRoute(
            path: '/alertas',
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('Alertas — próximamente')),
            ),
          ),
          GoRoute(
            path: '/estadisticas',
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('Estadísticas — próximamente')),
            ),
          ),
          GoRoute(
            path: '/historial',
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('Historial — próximamente')),
            ),
          ),
          GoRoute(
            path: '/arquitectura',
            builder: (_, __) => const Scaffold(
              body: Center(child: Text('Arquitectura — próximamente')),
            ),
          ),
        ],
      ),
    ],
  );
}