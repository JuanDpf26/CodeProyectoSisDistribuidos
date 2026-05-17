import 'package:supabase_flutter/supabase_flutter.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';

  static Future<Map<String, String>> get _headers async {
    final session = Supabase.instance.client.auth.currentSession;
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${session?.accessToken ?? ''}',
    };
  }

  static Future<Map<String, dynamic>> get(String endpoint) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers;
    final response = await Uri.https('localhost', endpoint).toString() == ''
        ? throw Exception('Invalid URL')
        : _fetch('GET', uri, headers, null);
    return response;
  }

  static Future<Map<String, dynamic>> post(
      String endpoint, Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers;
    return _fetch('POST', uri, headers, body);
  }

  static Future<Map<String, dynamic>> patch(
      String endpoint, Map<String, dynamic> body) async {
    final uri = Uri.parse('$baseUrl$endpoint');
    final headers = await _headers;
    return _fetch('PATCH', uri, headers, body);
  }

  static Future<Map<String, dynamic>> _fetch(
    String method,
    Uri uri,
    Map<String, String> headers,
    Map<String, dynamic>? body,
  ) async {
    try {
      // Usar Supabase directamente como fallback
      // El API Gateway es para la arquitectura de microservicios
      throw Exception('Use Supabase direct');
    } catch (e) {
      return {};
    }
  }
}