import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/supabase_service.dart';
import '../../data/models/user_model.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _errorMessage;
  String? _errorField;
  bool _justRegistered = false;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  String? get errorField => _errorField;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get justRegistered => _justRegistered;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    SupabaseService.authStateChanges.listen((event) async {
      switch (event.event) {
        case AuthChangeEvent.signedIn:
          if (!_justRegistered) await _loadProfile();
          break;
        case AuthChangeEvent.signedOut:
          _user = null;
          _status = AuthStatus.unauthenticated;
          notifyListeners();
          break;
        case AuthChangeEvent.tokenRefreshed:
          await _loadProfile();
          break;
        case AuthChangeEvent.initialSession:
          if (event.session != null) {
            await _loadProfile();
          } else {
            _status = AuthStatus.unauthenticated;
            notifyListeners();
          }
          break;
        default:
          break;
      }
    });

    final session = SupabaseService.currentSession;
    if (session != null) {
      final expiresAt = session.expiresAt;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (expiresAt != null && expiresAt > now) {
        await _loadProfile();
      } else {
        try {
          await SupabaseService.client.auth.refreshSession();
        } catch (e) {
          _status = AuthStatus.unauthenticated;
          notifyListeners();
        }
      }
    } else {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> _loadProfile() async {
    try {
      final uid = SupabaseService.currentUser!.id;
      final data = await SupabaseService.client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();

      if (data != null) {
        _user = UserModel.fromJson(data);
      } else {
        final authUser = SupabaseService.currentUser!;
        _user = UserModel(
          id: authUser.id,
          fullName: authUser.userMetadata?['full_name'] ??
              authUser.email?.split('@').first ??
              'Usuario',
          email: authUser.email ?? '',
          role: authUser.userMetadata?['role'] ?? 'ciudadano',
          createdAt: DateTime.now(),
        );
      }
      _status = AuthStatus.authenticated;
    } catch (e) {
      _status = AuthStatus.authenticated;
    }
    notifyListeners();
  }

  Future<({bool success, String? field})> signIn(
      String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    _errorField = null;
    _justRegistered = false;
    notifyListeners();
    try {
      await SupabaseService.signIn(email: email, password: password);
      return (success: true, field: null);
    } on AuthException catch (e) {
      _status = AuthStatus.unauthenticated;
      final result = _parseLoginError(e.message);
      _errorMessage = result.message;
      _errorField = result.field;
      notifyListeners();
      return (success: false, field: result.field);
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Error de conexión. Verifica tu internet.';
      notifyListeners();
      return (success: false, field: null);
    }
  }

  Future<({bool success, String? error})> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? cedula,
    String? localidad,
  }) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    _errorField = null;
    notifyListeners();
    try {
      _justRegistered = true;
      final response = await SupabaseService.signUp(
        email: email,
        password: password,
        fullName: fullName,
        role: role,
        cedula: cedula,
        localidad: localidad,
      );

      if (response.user != null) {
        await SupabaseService.client.auth.signOut();
        _user = null;
        _status = AuthStatus.unauthenticated;
        _justRegistered = false;
        notifyListeners();
        return (success: true, error: null);
      }

      _justRegistered = false;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return (success: false, error: 'No se pudo crear la cuenta');
    } on AuthException catch (e) {
      _justRegistered = false;
      _status = AuthStatus.unauthenticated;
      final msg = _parseRegisterError(e.message);
      _errorMessage = msg;
      notifyListeners();
      return (success: false, error: msg);
    } catch (e) {
      _justRegistered = false;
      _status = AuthStatus.unauthenticated;
      _errorMessage = 'Error inesperado. Intenta de nuevo.';
      notifyListeners();
      return (success: false, error: _errorMessage);
    }
  }

  Future<void> signOut() async {
    _status = AuthStatus.loading;
    _user = null;
    notifyListeners();
    await SupabaseService.signOut();
  }

  Future<void> refreshProfile() async {
    await _loadProfile();
  }

  void clearError() {
    _errorMessage = null;
    _errorField = null;
    notifyListeners();
  }

  ({String message, String? field}) _parseLoginError(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('invalid login') || m.contains('invalid credentials')) {
      return (message: 'Contraseña incorrecta. Inténtalo de nuevo.', field: 'password');
    }
    if (m.contains('user not found') || m.contains('no user found')) {
      return (message: 'No existe una cuenta con este correo.', field: 'email');
    }
    if (m.contains('email not confirmed')) {
      return (message: 'Debes confirmar tu correo antes de iniciar sesión.', field: 'email');
    }
    if (m.contains('too many requests') || m.contains('rate limit')) {
      return (message: 'Demasiados intentos. Espera unos minutos.', field: null);
    }
    if (m.contains('failed to fetch') || m.contains('network')) {
      return (message: 'Error de conexión. Verifica tu internet.', field: null);
    }
    return (message: msg, field: null);
  }

  String _parseRegisterError(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('email already') || m.contains('already registered') ||
        m.contains('already exists') || m.contains('user already')) {
      return 'Este correo ya está registrado. ¿Quieres iniciar sesión?';
    }
    if (m.contains('password should') || m.contains('password must')) {
      return 'La contraseña debe tener mínimo 6 caracteres e incluir un número.';
    }
    if (m.contains('invalid email') || m.contains('unable to validate')) {
      return 'El correo ingresado no es válido.';
    }
    if (m.contains('signup disabled')) {
      return 'El registro está temporalmente deshabilitado.';
    }
    if (m.contains('failed to fetch') || m.contains('network')) {
      return 'Error de conexión. Verifica tu internet.';
    }
    return msg;
  }
}