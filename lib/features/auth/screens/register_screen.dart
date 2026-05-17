import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/providers/auth_provider.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _cedulaCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();

  String _selectedRole = 'ciudadano';
  String _selectedLocalidad = 'Chapinero';
  bool _obscure = true;
  bool _obscureConfirm = true;

  // Estado de feedback inline
  bool _showSuccess = false;
  bool _showError = false;
  String _errorMsg = '';
  int _countdown = 4;

  final _roles = [
    {
      'value': 'ciudadano',
      'label': 'Ciudadano',
      'icon': Icons.person_outline,
      'desc': 'Reporta puntos críticos en tu zona',
    },
    {
      'value': 'autoridad_ambiental',
      'label': 'Autoridad Ambiental',
      'icon': Icons.shield_outlined,
      'desc': 'Requiere correo @.gov.co',
    },
    {
      'value': 'empresa_recoleccion',
      'label': 'Empresa de Recolección',
      'icon': Icons.business_outlined,
      'desc': 'Requiere NIT de empresa',
    },
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _cedulaCtrl.dispose();
    _orgCtrl.dispose();
    super.dispose();
  }

  // ── Validadores ─────────────────────────────────────────────────────────────

  String? _validateName(String? val) {
    if (val == null || val.trim().isEmpty) return 'El nombre es obligatorio';
    if (val.trim().split(' ').length < 2) return 'Ingresa nombre y apellido';
    if (val.trim().length < 5) return 'Nombre muy corto';
    return null;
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
    if (_selectedRole == 'empresa_recoleccion') {
      if (val.endsWith('.gov.co') || val.endsWith('.gov')) {
        return 'Las empresas no usan correo gubernamental';
      }
    }
    return null;
  }

  String? _validatePassword(String? val) {
    if (val == null || val.isEmpty) return 'La contraseña es obligatoria';
    if (val.length < 6) return 'Mínimo 6 caracteres';
    if (!RegExp(r'[0-9]').hasMatch(val)) return 'Debe incluir al menos un número';
    return null;
  }

  String? _validateConfirm(String? val) {
    if (val == null || val.isEmpty) return 'Confirma tu contraseña';
    if (val != _passCtrl.text) return 'Las contraseñas no coinciden';
    return null;
  }

  String? _validateCedula(String? val) {
    if (_selectedRole != 'ciudadano') return null;
    if (val == null || val.isEmpty) return 'La cédula es obligatoria';
    if (!RegExp(r'^\d{6,10}$').hasMatch(val))
      return 'Cédula inválida (6-10 dígitos)';
    return null;
  }

  String? _validateOrg(String? val) {
    if (_selectedRole == 'ciudadano') return null;
    if (val == null || val.trim().isEmpty) {
      return _selectedRole == 'autoridad_ambiental'
          ? 'Ingresa la entidad gubernamental'
          : 'Ingresa el nombre o NIT de la empresa';
    }
    return null;
  }

  // ── Countdown y redirección ──────────────────────────────────────────────────

  Future<void> _startCountdownAndRedirect() async {
    for (int i = _countdown; i >= 1; i--) {
      if (!mounted) return;
      setState(() => _countdown = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    if (mounted) context.go('/login');
  }

  // ── Registro ─────────────────────────────────────────────────────────────────

  Future<void> _register() async {
    setState(() {
      _showSuccess = false;
      _showError = false;
    });

    final isValid = _formKey.currentState!.validate();
    if (!isValid) return;

    final auth = context.read<AuthProvider>();
    final result = await auth.signUp(
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      fullName: _nameCtrl.text.trim(),
      role: _selectedRole,
      cedula: _cedulaCtrl.text.isEmpty ? null : _cedulaCtrl.text.trim(),
      localidad: _selectedLocalidad,
    );

    if (!mounted) return;

    if (result.success) {
      setState(() {
        _showSuccess = true;
        _countdown = 4;
      });
      _startCountdownAndRedirect();
    } else {
      setState(() {
        _showError = true;
        _errorMsg = result.error ?? 'Error inesperado. Intenta de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isLoading = auth.status == AuthStatus.loading;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F7F0),
      body: Center(
        child: Container(
          width: 620,
          margin: const EdgeInsets.symmetric(vertical: 32),
          padding: const EdgeInsets.all(36),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Volver ────────────────────────────────────────
                  GestureDetector(
                    onTap: () => context.go('/login'),
                    child: const Row(children: [
                      Icon(Icons.arrow_back,
                          size: 18, color: AppTheme.textSecondary),
                      SizedBox(width: 6),
                      Text('Volver al inicio de sesión',
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 13)),
                    ]),
                  ),
                  const SizedBox(height: 24),

                  // ── Header ────────────────────────────────────────
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.recycling,
                          color: AppTheme.primaryGreen, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('NUEVA CUENTA',
                            style: TextStyle(
                                color: AppTheme.primaryGreen,
                                fontSize: 10,
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.w600)),
                        Text('Únete a la red ciudadana',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 4),
                  const Text(
                      'Selecciona tu rol y completa tus datos para empezar.',
                      style: TextStyle(
                          color: AppTheme.textSecondary, fontSize: 13)),
                  const SizedBox(height: 20),

                  // ── Banner de éxito ───────────────────────────────
                  if (_showSuccess) ...[
                    _BannerSuccess(
                      role: _selectedRole,
                      name: _nameCtrl.text.trim().split(' ').first,
                      countdown: _countdown,
                      onGoNow: () => context.go('/login'),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ── Banner de error ───────────────────────────────
                  if (_showError) ...[
                    _BannerError(
                      message: _errorMsg,
                      onDismiss: () => setState(() => _showError = false),
                      onLogin: _errorMsg.contains('ya está registrado')
                          ? () => context.go('/login')
                          : null,
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ── Roles ─────────────────────────────────────────
                  const Text('Tipo de cuenta',
                      style: TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13)),
                  const SizedBox(height: 10),
                  Row(
                    children: _roles.map((r) {
                      final isSelected = _selectedRole == r['value'];
                      return Expanded(
                        child: GestureDetector(
                          onTap: _showSuccess
                              ? null
                              : () => setState(() {
                                    _selectedRole = r['value'] as String;
                                    _emailCtrl.clear();
                                    _showError = false;
                                  }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding:
                                const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.primaryGreen
                                    : AppTheme.borderColor,
                                width: isSelected ? 2 : 1,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              color: isSelected
                                  ? AppTheme.primaryGreen.withOpacity(0.04)
                                  : Colors.white,
                            ),
                            child: Column(children: [
                              Icon(r['icon'] as IconData,
                                  color: isSelected
                                      ? AppTheme.primaryGreen
                                      : AppTheme.textSecondary,
                                  size: 22),
                              const SizedBox(height: 6),
                              Text(r['label'] as String,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? AppTheme.primaryGreen
                                          : AppTheme.textPrimary),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 2),
                              Text(r['desc'] as String,
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textSecondary),
                                  textAlign: TextAlign.center),
                            ]),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // ── Nombre y correo ───────────────────────────────
                  Row(children: [
                    Expanded(
                      child: _Field(
                        label: 'Nombre completo *',
                        hint: 'María Fernanda Rojas',
                        controller: _nameCtrl,
                        validator: _validateName,
                        icon: Icons.person_outline,
                        enabled: !isLoading && !_showSuccess,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Field(
                        label: 'Correo electrónico *',
                        hint: _selectedRole == 'autoridad_ambiental'
                            ? 'usuario@entidad.gov.co'
                            : _selectedRole == 'empresa_recoleccion'
                                ? 'operador@empresa.com'
                                : 'correo@ejemplo.com',
                        controller: _emailCtrl,
                        validator: _validateEmail,
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !isLoading && !_showSuccess,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),

                  // ── Contraseñas ───────────────────────────────────
                  Row(children: [
                    Expanded(
                      child: _PasswordField(
                        label: 'Contraseña *',
                        hint: 'Mínimo 6 + un número',
                        controller: _passCtrl,
                        validator: _validatePassword,
                        obscure: _obscure,
                        enabled: !isLoading && !_showSuccess,
                        onToggle: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _PasswordField(
                        label: 'Confirmar contraseña *',
                        hint: 'Repite tu contraseña',
                        controller: _confirmPassCtrl,
                        validator: _validateConfirm,
                        obscure: _obscureConfirm,
                        enabled: !isLoading && !_showSuccess,
                        onToggle: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),

                  // ── Campos por rol ────────────────────────────────
                  if (_selectedRole == 'ciudadano')
                    Row(children: [
                      Expanded(
                        child: _Field(
                          label: 'Cédula de ciudadanía *',
                          hint: '1234567890',
                          controller: _cedulaCtrl,
                          validator: _validateCedula,
                          icon: Icons.badge_outlined,
                          keyboardType: TextInputType.number,
                          enabled: !isLoading && !_showSuccess,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Localidad de residencia',
                                style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              value: _selectedLocalidad,
                              decoration: const InputDecoration(),
                              items: AppConstants.localidades
                                  .map((l) => DropdownMenuItem(
                                      value: l,
                                      child: Text(l,
                                          style: const TextStyle(
                                              fontSize: 13))))
                                  .toList(),
                              onChanged: (isLoading || _showSuccess)
                                  ? null
                                  : (v) =>
                                      setState(() => _selectedLocalidad = v!),
                            ),
                          ],
                        ),
                      ),
                    ]),

                  if (_selectedRole != 'ciudadano')
                    _Field(
                      label: _selectedRole == 'autoridad_ambiental'
                          ? 'Entidad gubernamental *'
                          : 'Nombre o NIT de la empresa *',
                      hint: _selectedRole == 'autoridad_ambiental'
                          ? 'Ej. Secretaría Distrital de Ambiente'
                          : 'Ej. Empresa XYZ S.A.S o NIT 900123456',
                      controller: _orgCtrl,
                      validator: _validateOrg,
                      icon: _selectedRole == 'autoridad_ambiental'
                          ? Icons.account_balance_outlined
                          : Icons.business_outlined,
                      enabled: !isLoading && !_showSuccess,
                    ),

                  const SizedBox(height: 20),

                  // ── Aviso roles no ciudadano ──────────────────────
                  if (_selectedRole != 'ciudadano')
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.info_outline,
                            size: 16, color: Color(0xFFD97706)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _selectedRole == 'autoridad_ambiental'
                                ? 'Tu cuenta será verificada por el administrador antes de activarse.'
                                : 'Tu empresa será verificada antes de poder atender reportes.',
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF92400E)),
                          ),
                        ),
                      ]),
                    ),

                  // ── Botón ─────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          (isLoading || _showSuccess) ? null : _register,
                      child: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : _showSuccess
                              ? Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.check_circle_outline,
                                        size: 18),
                                    const SizedBox(width: 8),
                                    Text('Redirigiendo en $_countdown s...'),
                                  ],
                                )
                              : const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('Crear cuenta'),
                                    SizedBox(width: 8),
                                    Icon(Icons.arrow_forward, size: 18),
                                  ]),
                    ),
                  ),
                  const SizedBox(height: 16),

                  Center(
                    child: GestureDetector(
                      onTap: () => context.go('/login'),
                      child: RichText(
                        text: const TextSpan(
                          style: TextStyle(
                              color: AppTheme.textSecondary, fontSize: 14),
                          children: [
                            TextSpan(text: '¿Ya tienes cuenta? '),
                            TextSpan(
                              text: 'Inicia sesión',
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
      ),
    );
  }
}

// ── Widgets internos ──────────────────────────────────────────────────────────

class _BannerSuccess extends StatelessWidget {
  final String role;
  final String name;
  final int countdown;
  final VoidCallback onGoNow;

  const _BannerSuccess({
    required this.role,
    required this.name,
    required this.countdown,
    required this.onGoNow,
  });

  @override
  Widget build(BuildContext context) {
    final isPending = role != 'ciudadano';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6EE7B7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.check_circle_outline,
                color: Color(0xFF059669), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '¡Cuenta creada exitosamente, $name!',
                style: const TextStyle(
                    color: Color(0xFF065F46),
                    fontSize: 15,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(
            isPending
                ? 'Tu cuenta está pendiente de verificación por un administrador. Te notificaremos cuando esté activa.'
                : 'Ya puedes iniciar sesión con tu correo y contraseña.',
            style: const TextStyle(
                color: Color(0xFF047857), fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Redirigiendo al inicio de sesión en $countdown segundos...',
                  style: const TextStyle(
                      color: Color(0xFF059669),
                      fontSize: 12,
                      fontStyle: FontStyle.italic),
                ),
              ),
              GestureDetector(
                onTap: onGoNow,
                child: const Text(
                  'Ir ahora →',
                  style: TextStyle(
                      color: Color(0xFF059669),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BannerError extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;
  final VoidCallback? onLogin;

  const _BannerError({
    required this.message,
    required this.onDismiss,
    this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.error_outline,
                color: Color(0xFFDC2626), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                    color: Color(0xFF7F1D1D),
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
            ),
            GestureDetector(
              onTap: onDismiss,
              child: const Icon(Icons.close,
                  size: 18, color: Color(0xFFB91C1C)),
            ),
          ]),
          if (onLogin != null) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onLogin,
              child: const Text(
                'Ir a iniciar sesión →',
                style: TextStyle(
                    color: Color(0xFFDC2626),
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

class _Field extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool enabled;

  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    required this.icon,
    this.keyboardType,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 13)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          enabled: enabled,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, size: 18),
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool obscure;
  final bool enabled;
  final VoidCallback onToggle;

  const _PasswordField({
    required this.label,
    required this.hint,
    required this.controller,
    this.validator,
    required this.obscure,
    required this.enabled,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 13)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          enabled: enabled,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.lock_outline, size: 18),
            suffixIcon: IconButton(
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
              ),
              onPressed: onToggle,
            ),
          ),
        ),
      ],
    );
  }
}