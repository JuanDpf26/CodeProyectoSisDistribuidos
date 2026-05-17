import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/providers/auth_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
final supabase = Supabase.instance.client;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _totalReportes = 0;
  int _alertasActivas = 0;
  int _reportesResueltos = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
  try {
    final client = Supabase.instance.client;
    
    final reports = await client
        .from('reports')
        .select('id, status, localidad');
    
    final alerts = await client
        .from('alerts')
        .select('id')
        .eq('is_active', true);

    final health = await client
        .from('system_health')
        .select('service_name, status, latency_ms');

    final total = reports.length;
    final resueltos = reports.where((r) => r['status'] == 'resuelto').length;

    setState(() {
      _totalReportes = total;
      _reportesResueltos = resueltos;
      _alertasActivas = alerts.length;
      _loading = false;
    });
  } catch (e) {
    print('Error cargando dashboard: $e');
    setState(() => _loading = false);
  }
}

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final nombre = user?.fullName.split(' ').first ?? 'Usuario';

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _fechaHoy(),
                            style: const TextStyle(
                                color: AppTheme.textSecondary, fontSize: 13),
                          ),
                          Text(
                            'Hola, $nombre',
                            style: const TextStyle(
                                fontSize: 32, fontWeight: FontWeight.w700),
                          ),
                          const Text(
                            'Aquí está el estado de la gestión de residuos sólidos en Bogotá hoy.',
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () => context.go('/reportar'),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Nuevo reporte'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // KPI Cards
                  Row(
                    children: [
                      Expanded(
                        child: _KpiCard(
                          label: 'Reportes totales',
                          value: _totalReportes.toString(),
                          sub: '${_totalReportes - _reportesResueltos} activos',
                          icon: Icons.description_outlined,
                          iconColor: const Color(0xFF10B981),
                          iconBg: const Color(0xFFD1FAE5),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _KpiCard(
                          label: 'Alertas activas',
                          value: _alertasActivas.toString(),
                          sub: 'Requieren atención',
                          icon: Icons.warning_amber_outlined,
                          iconColor: const Color(0xFFF59E0B),
                          iconBg: const Color(0xFFFEF3C7),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _KpiCard(
                          label: 'Reportes resueltos',
                          value: _reportesResueltos.toString(),
                          sub: _totalReportes > 0
                              ? '${((_reportesResueltos / _totalReportes) * 100).toStringAsFixed(0)}% del total'
                              : '0% del total',
                          icon: Icons.check_circle_outline,
                          iconColor: const Color(0xFF3B82F6),
                          iconBg: const Color(0xFFDBEAFE),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _KpiCard(
                          label: 'Tiempo promedio',
                          value: '2.4h',
                          sub: 'De respuesta',
                          icon: Icons.timer_outlined,
                          iconColor: const Color(0xFF8B5CF6),
                          iconBg: const Color(0xFFEDE9FE),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Reportes por localidad
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Reportes por localidad',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16)),
                                Text('Distribución actual de incidencias en Bogotá',
                                    style: TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 12)),
                              ],
                            ),
                            TextButton(
                              onPressed: () => context.go('/reportes'),
                              child: const Row(children: [
                                Text('Ver todos'),
                                SizedBox(width: 4),
                                Icon(Icons.arrow_forward, size: 16),
                              ]),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _LocalidadesGrid(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  String _fechaHoy() {
    final now = DateTime.now();
    final dias = [
      'lunes', 'martes', 'miércoles', 'jueves',
      'viernes', 'sábado', 'domingo'
    ];
    final meses = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
    ];
    return '${dias[now.weekday - 1]}, ${now.day} de ${meses[now.month - 1]} de ${now.year}';
  }
}

// ignore: must_be_immutable
class _LocalidadesGrid extends StatefulWidget {
  @override
  State<_LocalidadesGrid> createState() => _LocalidadesGridState();
}

class _LocalidadesGridState extends State<_LocalidadesGrid> {
  Map<String, int> localidadCount = {};

  final localidades = [
    'Usaquén', 'Chapinero', 'Santa Fe', 'San Cristóbal', 'Usme',
    'Tunjuelito', 'Bosa', 'Kennedy', 'Fontibón', 'Engativá',
    'Suba', 'Barrios Unidos', 'Teusaquillo', 'Los Mártires', 'Antonio Nariño',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await supabase.from('reports').select('localidad');
      final Map<String, int> counts = {};
      for (var r in data) {
        final loc = r['localidad'] ?? 'Otra';
        counts[loc] = (counts[loc] ?? 0) + 1;
      }
      setState(() => localidadCount = counts);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: localidades.map((loc) {
        final count = localidadCount[loc] ?? 0;
        final hasReports = count > 0;
        return Container(
          width: 120,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: hasReports
                ? AppTheme.primaryGreen.withOpacity(0.08)
                : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: hasReports
                  ? AppTheme.primaryGreen.withOpacity(0.3)
                  : AppTheme.borderColor,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(loc,
                  style: TextStyle(
                    fontSize: 11,
                    color: hasReports
                        ? AppTheme.primaryGreen
                        : AppTheme.textSecondary,
                  )),
              const SizedBox(height: 8),
              Text(count.toString(),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: hasReports
                        ? AppTheme.primaryGreen
                        : AppTheme.textPrimary,
                  )),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label, value, sub;
  final IconData icon;
  final Color iconColor, iconBg;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: iconBg, borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, color: iconColor, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(value,
              style: const TextStyle(
                  fontSize: 28, fontWeight: FontWeight.w700)),
          Text(sub,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}

// Helper para acceder a supabase
