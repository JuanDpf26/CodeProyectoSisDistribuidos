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

  void _showValidationDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 360,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.warning_amber_outlined,
                    color: Colors.orange.shade700, size: 44),
              ),
              const SizedBox(height: 16),
              const Text('Campos incompletos',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              const Text(
                'Por favor ingresa tu correo y contraseña para continuar.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Entendido'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAuthErrorDialog(String message,
      {bool isPasswordError = false}) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 380,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isPasswordError
                      ? Icons.lock_outline
                      : Icons.email_outlined,
                  color: Colors.red.shade600,
                  size: 44,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                isPasswordError
                    ? 'Contraseña incorrecta'
                    : 'Correo no encontrado',
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 14,
                    height: 1.5),
              ),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Intentar de nuevo'),
                  ),
                ),
                if (!isPasswordError) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.go('/register');
                      },
                      child: const Text('Registrarse'),
                    ),
                  ),
                ],
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _login() async {
    setState(() {
      _emailError = null;
      _passError = null;
    });

    final isValid = _formKey.currentState!.validate();
    if (!isValid) {
      _showValidationDialog();
      return;
    }

    final auth = context.read<AuthProvider>();
    final result = await auth.signIn(
      _emailCtrl.text.trim(),
      _passCtrl.text,
    );

    if (!result.success && mounted) {
      if (result.field == 'password') {
        setState(() {
          _passError = auth.errorMessage;
          _passCtrl.clear();
        });
        _formKey.currentState!.validate();
        _showAuthErrorDialog(
          auth.errorMessage ?? 'Contraseña incorrecta',
          isPasswordError: true,
        );
        Future.delayed(const Duration(milliseconds: 300), () {
          _passFocus.requestFocus();
        });
      } else if (result.field == 'email') {
        setState(() => _emailError = auth.errorMessage);
        _formKey.currentState!.validate();
        _showAuthErrorDialog(auth.errorMessage ?? 'Correo no encontrado');
      } else {
        _showAuthErrorDialog(auth.errorMessage ?? 'Error de autenticación');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: AppTheme.bgLight,
      body: Row(
        children: [
          // Panel izquierdo verde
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                  horizontal: 48, vertical: 40),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Inicia sesión',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text(
                        'Accede a tu panel personalizado según tu rol.',
                        style:
                            TextStyle(color: AppTheme.textSecondary)),
                    const SizedBox(height: 28),
                    const Text('Selecciona tu rol',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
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
                          }),
                        )),
                    const SizedBox(height: 20),

                    // Email
                    const Text('Correo electrónico',
                        style: TextStyle(
                            fontWeight: FontWeight.w500, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailCtrl,
                      focusNode: _emailFocus,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !isLoading,
                      onChanged: (_) =>
                          setState(() => _emailError = null),
                      validator: _validateEmail,
                      autovalidateMode: AutovalidateMode.always,
                      decoration: InputDecoration(
                        hintText: _roles.firstWhere((r) =>
                            r['value'] == _selectedRole)['hint'] as String,
                        prefixIcon:
                            const Icon(Icons.email_outlined, size: 18),
                        errorStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Password
                    const Text('Contraseña',
                        style: TextStyle(
                            fontWeight: FontWeight.w500, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passCtrl,
                      focusNode: _passFocus,
                      obscureText: _obscure,
                      enabled: !isLoading,
                      onChanged: (_) =>
                          setState(() => _passError = null),
                      validator: _validatePassword,
                      autovalidateMode: AutovalidateMode.always,
                      decoration: InputDecoration(
                        hintText: '••••••••',
                        prefixIcon:
                            const Icon(Icons.lock_outline, size: 18),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 18,
                          ),
                          onPressed: () =>
                              setState(() => _obscure = !_obscure),
                        ),
                        errorStyle: const TextStyle(fontSize: 12),
                      ),
                      onFieldSubmitted: (_) => _login(),
                    ),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _login,
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2))
                            : const Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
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
                                color: AppTheme.textSecondary,
                                fontSize: 14),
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
            ),
          ),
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
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected
                ? AppTheme.primaryGreen
                : AppTheme.borderColor,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
          color: selected
              ? AppTheme.primaryGreen.withOpacity(0.04)
              : Colors.white,
        ),
        child: Row(children: [
          Icon(icon,
              color: selected
                  ? AppTheme.primaryGreen
                  : AppTheme.textSecondary,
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
                        fontSize: 12,
                        color: AppTheme.textSecondary)),
              ],
            ),
          ),
          if (selected)
            Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: AppTheme.primaryGreen,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check,
                  color: Colors.white, size: 12),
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
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
            style: const TextStyle(
                color: Colors.white60, fontSize: 11)),
      ]),
    );
  }
}