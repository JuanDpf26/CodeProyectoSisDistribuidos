import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../../core/theme/app_theme.dart';

class MainLayout extends StatelessWidget {
  final Widget child;
  const MainLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    return Scaffold(
      body: Row(
        children: [
          _Sidebar(currentLocation: location),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final String currentLocation;
  const _Sidebar({required this.currentLocation});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Container(
      width: 240,
      color: Colors.white,
      child: Column(
        children: [
          // Logo
          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.location_on,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: 10),
                const Text(
                  'EcoBogotá',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      color: AppTheme.primaryGreen),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          const SizedBox(height: 8),

          // Nav items
          _NavItem(
            icon: Icons.dashboard_outlined,
            label: 'Dashboard',
            route: '/dashboard',
            current: currentLocation,
          ),
          _NavItem(
            icon: Icons.add_location_outlined,
            label: 'Reportar',
            route: '/reportar',
            current: currentLocation,
          ),
          _NavItem(
            icon: Icons.list_alt_outlined,
            label: 'Reportes',
            route: '/reportes',
            current: currentLocation,
          ),
          _NavItem(
            icon: Icons.warning_amber_outlined,
            label: 'Alertas',
            route: '/alertas',
            current: currentLocation,
          ),
          _NavItem(
            icon: Icons.bar_chart_outlined,
            label: 'Estadísticas',
            route: '/estadisticas',
            current: currentLocation,
          ),
          _NavItem(
            icon: Icons.history_outlined,
            label: 'Historial',
            route: '/historial',
            current: currentLocation,
          ),
          _NavItem(
            icon: Icons.account_tree_outlined,
            label: 'Arquitectura',
            route: '/arquitectura',
            current: currentLocation,
          ),

          const Spacer(),
          const Divider(height: 1),

          // Usuario actual
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Avatar con iniciales
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withOpacity(0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.primaryGreen.withOpacity(0.2),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      user?.initials ?? 'U',
                      style: const TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Usuario',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      Text(
                        user?.roleLabel ?? 'Ciudadano',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Cerrar sesión
          Padding(
            padding: const EdgeInsets.only(left: 8, right: 8, bottom: 12),
            child: ListTile(
              dense: true,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
              leading: const Icon(Icons.logout,
                  size: 18, color: AppTheme.textSecondary),
              title: const Text(
                'Cerrar Sesión',
                style: TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary),
              ),
              onTap: () async {
                await auth.signOut();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final String current;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = current == route;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: isActive
            ? AppTheme.primaryGreen.withOpacity(0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        dense: true,
        leading: Icon(
          icon,
          size: 20,
          color: isActive
              ? AppTheme.primaryGreen
              : AppTheme.textSecondary,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight:
                isActive ? FontWeight.w600 : FontWeight.w400,
            color: isActive
                ? AppTheme.primaryGreen
                : AppTheme.textPrimary,
          ),
        ),
        onTap: () => context.go(route),
      ),
    );
  }
}