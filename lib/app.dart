import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/crm/menu_grid_screen.dart';
import 'screens/crm/menu_public_screen.dart';
import 'screens/sysadmin/sysadmin_wrapper.dart';
import 'utils/japandi_theme.dart';

class MenuQRApp extends ConsumerWidget {
  const MenuQRApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estadoAuth = ref.watch(authStateProvider);

    return MaterialApp(
      title: 'MenuQR — Carta Digital Gastronómica',
      debugShowCheckedModeBanner: false,
      theme: JapandiTheme.lightTheme,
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
          if (uri.pathSegments.isNotEmpty &&
              uri.pathSegments.first == 'panel-maestro-96x') {
            return MaterialPageRoute(
              builder: (context) => const SysadminWrapper(),
            );
          }
        }
        return null;
      },
      home: estadoAuth.when(
        loading: () => const Scaffold(
          backgroundColor: JapandiColors.hinokiPaper,
          body: Center(
            child: CircularProgressIndicator(
              color: JapandiColors.deepMoss,
            ),
          ),
        ),
        error: (_, __) => const LoginScreen(),
        data: (usuario) {
          if (usuario == null) return const LoginScreen();
          if (usuario.email == 'ocampoe398@gmail.com') {
            return const SysadminWrapper();
          }
          return const MenuGridScreen();
        },
      ),
    );
  }
}
