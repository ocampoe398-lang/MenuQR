import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../providers/auth_provider.dart';
import '../../providers/sysadmin_provider.dart';
import '../../providers/categorias_provider.dart';

class SysadminDashboardScreen extends ConsumerWidget {
  const SysadminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuariosAsync = ref.watch(todosLosUsuariosProvider);
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text('Panel Central de Cuentas'),
        backgroundColor: const Color(0xFF1E1E2C),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión Administrador',
            onPressed: () {
              ref.read(authServiceProvider).cerrarSesion();
            },
          ),
        ],
      ),
      body: usuariosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (usuarios) {
          if (usuarios.isEmpty) {
            return const Center(child: Text('No hay cuentas registradas.'));
          }
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total de Registros: ${usuarios.length}',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1E2C),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      itemCount: usuarios.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final u = usuarios[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF1E1E2C).withValues(alpha: 0.1),
                            child: const Icon(Icons.store, color: Color(0xFF1E1E2C)),
                          ),
                          title: Text(
                            u.nombreNegocio.isNotEmpty ? u.nombreNegocio : 'Sin Negocio',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text('Dueño: ${u.nombre} (${u.email})'),
                              Text('Registrado: ${dateFormat.format(u.createdAt)}'),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Chip(
                                label: Text(
                                  u.activo ? 'Activa' : 'Inactiva',
                                  style: TextStyle(
                                    color: u.activo ? Colors.green.shade700 : Colors.red.shade700,
                                    fontSize: 12,
                                  ),
                                ),
                                backgroundColor: u.activo ? Colors.green.shade50 : Colors.red.shade50,
                                padding: EdgeInsets.zero,
                              ),
                              const SizedBox(width: 8),
                              PopupMenuButton<String>(
                                onSelected: (value) async {
                                  final firestore = ref.read(firestoreServiceProvider);
                                  final auth = ref.read(authServiceProvider);
                                  
                                  if (value == 'toggle') {
                                    await firestore.toggleEstadoUsuario(u.uid, !u.activo);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text(u.activo ? 'Cuenta bloqueada' : 'Cuenta reactivada')),
                                      );
                                    }
                                  } else if (value == 'reset') {
                                    await auth.recuperarContrasena(u.email);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Correo de restablecimiento enviado a ${u.email}')),
                                      );
                                    }
                                  } else if (value == 'delete') {
                                    // Confirmación antes de borrar
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: const Text('Eliminar cuenta'),
                                        content: Text('¿Seguro que deseas eliminar el negocio de ${u.nombre}? Perderán el acceso a su menú permanentemente.'),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(ctx),
                                            child: const Text('Cancelar'),
                                          ),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                            onPressed: () async {
                                              Navigator.pop(ctx);
                                              await firestore.eliminarUsuario(u.uid);
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('Cuenta eliminada')),
                                                );
                                              }
                                            },
                                            child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
                                          ),
                                        ],
                                      ),
                                    );
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'toggle',
                                    child: Row(
                                      children: [
                                        Icon(u.activo ? Icons.block : Icons.check_circle, 
                                            color: u.activo ? Colors.red : Colors.green, size: 20),
                                        const SizedBox(width: 8),
                                        Text(u.activo ? 'Bloquear cuenta' : 'Reactivar cuenta'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'reset',
                                    child: Row(
                                      children: [
                                        Icon(Icons.lock_reset, color: Colors.blue, size: 20),
                                        SizedBox(width: 8),
                                        Text('Forzar cambio de clave'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_forever, color: Colors.red, size: 20),
                                        SizedBox(width: 8),
                                        Text('Eliminar permanente'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
