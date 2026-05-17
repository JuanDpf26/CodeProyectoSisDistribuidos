import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/app_constants.dart';

class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConstants.supabaseUrl,
      anonKey: AppConstants.supabaseAnonKey,
    );
  }

  static User? get currentUser => client.auth.currentUser;
  static Session? get currentSession => client.auth.currentSession;
  static bool get isAuthenticated => currentUser != null;

  static Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? cedula,
    String? localidad,
  }) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {
        'full_name': fullName,
        'role': role,
        'cedula': cedula,
        'localidad': localidad ?? 'Bogotá',
      },
    );

    // El trigger en Supabase crea el perfil automáticamente.
    // Solo hacemos upsert como respaldo por si el trigger falla.
    if (response.user != null) {
      try {
        await client.from('profiles').upsert({
          'id': response.user!.id,
          'full_name': fullName,
          'email': email,
          'role': role,
          'cedula': cedula,
          'localidad': localidad ?? 'Bogotá',
        });
      } on PostgrestException catch (e) {
        // Si falla el upsert del perfil relanzamos con mensaje claro
        throw AuthException(
          'No se pudo crear el perfil: ${e.message}',
        );
      }
    }

    return response;
  }

  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;
}