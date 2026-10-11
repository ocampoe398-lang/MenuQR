import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/crm/menu_grid_screen.dart';
import 'screens/crm/menu_public_screen.dart';
import 'screens/sysadmin/sysadmin_wrapper.dart';

class MenuQRApp extends ConsumerWidget {
  const MenuQRApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estadoAuth = ref.watch(authStateProvider);

    return MaterialApp(
      title: 'MenuQR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      onGenerateRoute: (settings) {
        if (settings.name != null) {
          final uri = Uri.parse(settings.name!);
          
          // Menú público
          if (uri.pathSegments.length == 2 && uri.pathSegments.first == 'menu') {
            final uid = uri.pathSegments[1];
            return MaterialPageRoute(
              builder: (context) => MenuPublicScreen(uid: uid),
            );
          }
          
          // Portal de Administración Global (Oculto)
          if (uri.pathSegments.isNotEmpty && uri.pathSegments.first == 'panel-maestro-96x') {
            return MaterialPageRoute(
              builder: (context) => const SysadminWrapper(),
            );
          }
        }
        return null;
      },
      home: estadoAuth.when(
        // Cargando estado de auth (splash implícito)
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        // Error de Firebase
        error: (_, __) => const LoginScreen(),
        // Ruta según si hay sesión activa
        data: (usuario) {
            if (usuario == null) return const LoginScreen(); if (usuario.email == 'ocampoe398@gmail.com') return const SysadminWrapper(); return const MenuGridScreen(); },
      ),
    );
  }
}
