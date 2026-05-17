
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/providers/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();

  String _selectedRole = 'ciudadano';
  bool _obscure = true;
  String? _emailError;
  String? _passError;
  bool _showSuccess = false;
  bool _showError = false;
  String _errorMsg = '';

  final _roles = [
    {
      'value': 'ciudadano',
      'label': 'Ciudadano',
      'sub': 'Reporta puntos críticos en tu zona',
      'icon': Icons.person_outline,
      'hint': 'ej. maria@gmail.com',
    },
    {
      'value': 'autoridad_ambiental',
      'label': 'Autoridad Ambiental',
      'sub': 'Monitorea y gestiona alertas',
      'icon': Icons.shield_outlined,
      'hint': 'ej. usuario@entidad.gov.co',
    },
    {
      'value': 'empresa_recoleccion',
      'label': 'Empresa de Recolección',
      'sub': 'Atiende y resuelve reportes',
      'icon': Icons.business_outlined,
      'hint': 'ej. operador@empresa.com.co',
    },
  ];

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  String? _validateEmail(String? val) {
    if (val == null || val.isEmpty) return 'El correo es obligatorio';
    final regex = RegExp(r'^[\w\.\-]+@[\w\.\-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(val)) return 'Ingresa un correo válido';
    if (_selectedRole == 'autoridad_ambiental') {
      if (!val.endsWith('.gov.co') && !val.endsWith('.gov')) {
        return 'La autoridad ambiental debe usar correo .gov.co';
      }
    }
    if (_emailError != null) return _emailError;
    return null;
  }

  String? _validatePassword(String? val) {
    if (val == null || val.isEmpty) return 'La contraseña es obligatoria';
    if (val.length < 6) return 'Mínimo 6 caracteres';
    if (_passError != null) return _passError;
    return null;
  }

  Future<void> _login() async {
    setState(() {
      _emailError = null;
      _passError = null;
      _showSuccess = false;
      _showError = false;
    });

    final isValid = _formKey.currentState!.validate();
    if (!isValid) return;

    final auth = context.read<AuthProvider>();
    final result = await auth.signIn(
      _emailCtrl.text.trim(),
      _passCtrl.text,
    );

    if (!mounted) return;

    if (result.success) {
      final userName = auth.user?.fullName.split(' ').first ?? '';
      setState(() => _showSuccess = true);
      // GoRouter redirige solo cuando AuthStatus cambia a authenticated
    } else {
      if (result.field == 'password') {
        setState(() {
          _passError = auth.errorMessage;
          _showError = true;
          _errorMsg = auth.errorMessage ?? 'Contraseña incorrecta. Inténtalo de nuevo.';
        });
        _passCtrl.clear();
        _formKey.currentState!.validate();
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _passFocus.requestFocus();
        });
      } else if (result.field == 'email') {
        setState(() {
          _emailError = auth.errorMessage;
          _showError = true;
          _errorMsg = auth.errorMessage ?? 'No existe una cuenta con este correo.';
        });
        _formKey.currentState!.validate();
      } else {
        setState(() {
          _showError = true;
          _errorMsg = auth.errorMessage ?? 'Error de conexión. Verifica tu internet.';
        });
      }
    }
  }

  Widget _buildForm(BuildContext context, bool isLoading, bool isMobile) {
    final auth = context.watch<AuthProvider>();
    final userName = _showSuccess
        ? (auth.user?.fullName.split(' ').first ?? '')
        : '';

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 24 : 48,
        vertical: isMobile ? 32 : 40,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.recycling,
                      color: AppTheme.primaryGreen, size: 20),
                ),
                const SizedBox(width: 8),
                const Text('EcoBogotá',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppTheme.primaryGreen)),
              ]),
              const SizedBox(height: 24),
            ],

            const Text('Inicia sesión',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Accede a tu panel personalizado según tu rol.',
                style: TextStyle(color: AppTheme.textSecondary)),
            const SizedBox(height: 24),

            // ── Banner éxito ──────────────────────────────────────
            if (_showSuccess) ...[
              _BannerFeedback(
                type: _FeedbackType.success,
                message: userName.isNotEmpty
                    ? '¡Bienvenido, $userName! Ingresando a tu panel...'
                    : '¡Inicio de sesión exitoso! Ingresando...',
                trailing: const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFF059669)),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ── Banner error ──────────────────────────────────────
            if (_showError) ...[
              _BannerFeedback(
                type: _FeedbackType.error,
                message: _errorMsg,
                onDismiss: () => setState(() => _showError = false),
                actionLabel: _errorMsg.toLowerCase().contains('cuenta') ||
                        _errorMsg.toLowerCase().contains('correo')
                    ? 'Regístrate aquí →'
                    : null,
                onAction: _errorMsg.toLowerCase().contains('cuenta') ||
                        _errorMsg.toLowerCase().contains('correo')
                    ? () => context.go('/register')
                    : null,
              ),
              const SizedBox(height: 16),
            ],

            // ── Selector de rol ───────────────────────────────────
            const Text('Selecciona tu rol',
                style:
                    TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 10),

            ..._roles.map((r) => _RoleCard(
                  value: r['value'] as String,
                  label: r['label'] as String,
                  sub: r['sub'] as String,
                  icon: r['icon'] as IconData,
                  selected: _selectedRole == r['value'],
                  onTap: () => setState(() {
                    _selectedRole = r['value'] as String;
                    _emailError = null;
                    _passError = null;
                    _showError = false;
                    _showSuccess = false;
                  }),
                )),
            const SizedBox(height: 20),

            // ── Email ─────────────────────────────────────────────
            const Text('Correo electrónico',
                style:
                    TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _emailCtrl,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
              enabled: !isLoading && !_showSuccess,
              onChanged: (_) => setState(() => _emailError = null),
              validator: _validateEmail,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                hintText: _roles.firstWhere(
                    (r) => r['value'] == _selectedRole)['hint'] as String,
                prefixIcon: const Icon(Icons.email_outlined, size: 18),
              ),
            ),
            const SizedBox(height: 14),

            // ── Password ──────────────────────────────────────────
            const Text('Contraseña',
                style:
                    TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
            const SizedBox(height: 6),
            TextFormField(
              controller: _passCtrl,
              focusNode: _passFocus,
              obscureText: _obscure,
              enabled: !isLoading && !_showSuccess,
              onChanged: (_) => setState(() => _passError = null),
              validator: _validatePassword,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                hintText: '••••••••',
                prefixIcon: const Icon(Icons.lock_outline, size: 18),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 18,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              onFieldSubmitted: (_) =>
                  (!isLoading && !_showSuccess) ? _login() : null,
            ),
            const SizedBox(height: 24),

            // ── Botón ─────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (isLoading || _showSuccess) ? null : _login,
                child: isLoading || _showSuccess
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Ingresando...'),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Iniciar sesión'),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, size: 18),
                        ]),
              ),
            ),
            const SizedBox(height: 16),

            Center(
              child: GestureDetector(
                onTap: () => context.go('/register'),
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                        color: AppTheme.textSecondary, fontSize: 14),
                    children: [
                      TextSpan(text: '¿No tienes cuenta? '),
                      TextSpan(
                        text: 'Regístrate aquí',
                        style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.status == AuthStatus.loading;
    final isMobile = MediaQuery.of(context).size.width < 800;

    if (isMobile) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(child: _buildForm(context, isLoading, true)),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: Row(
        children: [
          // Panel izquierdo
          Expanded(
            child: Container(
              color: AppTheme.primaryGreen,
              padding: const EdgeInsets.all(48),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.recycling,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('PLATAFORMA DISTRIBUIDA',
                            style: TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                                letterSpacing: 1)),
                        Text('Gestión de Residuos Bogotá',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15)),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 64),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          height: 1.2),
                      children: [
                        TextSpan(
                            text: 'Una ciudad ',
                            style: TextStyle(color: Colors.white)),
                        TextSpan(
                            text: 'más limpia\n',
                            style: TextStyle(color: Color(0xFF86EFAC))),
                        TextSpan(
                            text: 'empieza con un\nreporte.',
                            style: TextStyle(color: Colors.white)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Conectamos ciudadanos, autoridades ambientales y empresas de recolección en una sola plataforma para responder a los puntos críticos de basura en tiempo real.',
                    style: TextStyle(
                        color: Colors.white70, fontSize: 15, height: 1.6),
                  ),
                  const SizedBox(height: 48),
                  Row(children: [
                    _StatBadge(value: '20', label: 'Localidades'),
                    const SizedBox(width: 12),
                    _StatBadge(value: '1.2k', label: 'Reportes/mes'),
                    const SizedBox(width: 12),
                    _StatBadge(value: '92%', label: 'Resueltos'),
                  ]),
                ],
              ),
            ),
          ),

          // Panel derecho
          Container(
            width: 500,
            color: Colors.white,
            child: _buildForm(context, isLoading, false),
          ),
        ],
      ),
    );
  }
}

// ── Widgets compartidos ───────────────────────────────────────────────────────

enum _FeedbackType { success, error, warning, info }

class _BannerFeedback extends StatelessWidget {
  final _FeedbackType type;
  final String message;
  final VoidCallback? onDismiss;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;

  const _BannerFeedback({
    required this.type,
    required this.message,
    this.onDismiss,
    this.actionLabel,
    this.onAction,
    this.trailing,
  });

  Color get _bg => switch (type) {
        _FeedbackType.success => const Color(0xFFECFDF5),
        _FeedbackType.error => const Color(0xFFFEF2F2),
        _FeedbackType.warning => const Color(0xFFFFFBEB),
        _FeedbackType.info => const Color(0xFFEFF6FF),
      };

  Color get _border => switch (type) {
        _FeedbackType.success => const Color(0xFF6EE7B7),
        _FeedbackType.error => const Color(0xFFFCA5A5),
        _FeedbackType.warning => const Color(0xFFFCD34D),
        _FeedbackType.info => const Color(0xFF93C5FD),
      };

  Color get _iconColor => switch (type) {
        _FeedbackType.success => const Color(0xFF059669),
        _FeedbackType.error => const Color(0xFFDC2626),
        _FeedbackType.warning => const Color(0xFFD97706),
        _FeedbackType.info => const Color(0xFF2563EB),
      };

  Color get _textColor => switch (type) {
        _FeedbackType.success => const Color(0xFF065F46),
        _FeedbackType.error => const Color(0xFF7F1D1D),
        _FeedbackType.warning => const Color(0xFF78350F),
        _FeedbackType.info => const Color(0xFF1E3A5F),
      };

  IconData get _icon => switch (type) {
        _FeedbackType.success => Icons.check_circle_outline,
        _FeedbackType.error => Icons.error_outline,
        _FeedbackType.warning => Icons.warning_amber_outlined,
        _FeedbackType.info => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(_icon, color: _iconColor, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: TextStyle(
                      color: _textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.4)),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
            if (onDismiss != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onDismiss,
                child: Icon(Icons.close, size: 16, color: _iconColor),
              ),
            ],
          ]),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionLabel!,
                style: TextStyle(
                    color: _iconColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String value, label, sub;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.value,
    required this.label,
    required this.sub,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? AppTheme.primaryGreen : AppTheme.borderColor,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? AppTheme.primaryGreen.withOpacity(0.04)
              : Colors.white,
        ),
        child: Row(children: [
          Icon(icon,
              color:
                  selected ? AppTheme.primaryGreen : AppTheme.textSecondary,
              size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: selected
                            ? AppTheme.primaryGreen
                            : AppTheme.textPrimary)),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          if (selected)
            Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                  color: AppTheme.primaryGreen, shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.white, size: 12),
            ),
        ]),
      ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final String value, label;
  const _StatBadge({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(children: [
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700)),
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ]),
    );
  }
}