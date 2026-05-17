import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/services/supabase_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'shared/providers/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService.initialize();
  runApp(const EcoBogotaApp());
}

class EcoBogotaApp extends StatelessWidget {
  const EcoBogotaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider(),
      child: Builder(
        builder: (context) {
          final auth = context.watch<AuthProvider>();
          return MaterialApp.router(
            title: 'EcoBogotá',
            theme: AppTheme.lightTheme,
            debugShowCheckedModeBanner: false,
            routerConfig: createRouter(auth),
          );
        },
      ),
    );
  }
}