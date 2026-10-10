import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import 'sysadmin_dashboard_screen.dart';
import 'sysadmin_login_screen.dart';

class SysadminWrapper extends ConsumerWidget {
  const SysadminWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estadoAuth = ref.watch(authStateProvider);

    return estadoAuth.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => const SysadminLoginScreen(),
      data: (usuario) {
        if (usuario != null) {
          if (usuario.email == 'ocampoe398@gmail.com') {
            return const SysadminDashboardScreen();
          } else {
            // Usuario autenticado pero NO es el administrador
            return const _AccesoDenegadoScreen();
          }
        }
        return const SysadminLoginScreen();
      },
    );
  }
}

class _AccesoDenegadoScreen extends ConsumerWidget {
  const _AccesoDenegadoScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E2C),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security_update_warning, color: Colors.redAccent, size: 80),
            const SizedBox(height: 16),
            const Text(
              'ACCESO DENEGADO',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            const Text(
              'Esta cuenta no tiene privilegios de administrador global.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
              onPressed: () {
                ref.read(authServiceProvider).cerrarSesion();
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Cerrar Sesión y Volver'),
            )
          ],
        ),
      ),
    );
  }
}
