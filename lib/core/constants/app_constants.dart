class AppConstants {
  // Supabase — reemplaza con tus keys de supabase.com > Settings > API
  static const String supabaseUrl = 'https://osnlrqmtgiwjeqomvifj.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9zbmxycW10Z2l3amVxb212aWZqIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg5MjY5MTEsImV4cCI6MjA5NDUwMjkxMX0.7-nmC9mJHmLc4dHfLb7F9N4qMT0LKH_jmRI2oceyG1E';

  // App
  static const String appName = 'EcoBogotá';

  // Localidades de Bogotá
  static const List<String> localidades = [
    'Usaquén', 'Chapinero', 'Santa Fe', 'San Cristóbal', 'Usme',
    'Tunjuelito', 'Bosa', 'Kennedy', 'Fontibón', 'Engativá',
    'Suba', 'Barrios Unidos', 'Teusaquillo', 'Los Mártires',
    'Antonio Nariño', 'Puente Aranda', 'Candelaria', 'Rafael Uribe',
    'Ciudad Bolívar', 'Sumapaz',
  ];

  // Tipos de residuo
  static const List<String> wasteTypes = [
    'organicos', 'escombros', 'peligrosos',
    'voluminosos', 'mixtos', 'electronicos',
  ];

  // Niveles de urgencia
  static const List<String> urgencyLevels = [
    'baja', 'media', 'alta', 'critica',
  ];
}