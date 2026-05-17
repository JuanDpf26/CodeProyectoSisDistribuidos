class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String role;
  final String? cedula;
  final String? localidad;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.cedula,
    this.localidad,
    this.phone,
    this.avatarUrl,
    this.isActive = true,
    required this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'ciudadano',
      cedula: json['cedula'],
      localidad: json['localidad'],
      phone: json['phone'],
      avatarUrl: json['avatar_url'],
      isActive: json['is_active'] ?? true,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  String get roleLabel {
    switch (role) {
      case 'autoridad_ambiental': return 'Autoridad Ambiental';
      case 'empresa_recoleccion': return 'Empresa de Recolección';
      default: return 'Ciudadano';
    }
  }

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return fullName.isNotEmpty ? fullName[0].toUpperCase() : 'U';
  }
}