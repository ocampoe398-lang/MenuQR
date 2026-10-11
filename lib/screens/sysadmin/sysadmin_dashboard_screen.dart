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
          final isMobile = MediaQuery.of(context).size.width < 600;

          return Padding(
            padding: EdgeInsets.all(isMobile ? 12.0 : 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total de Registros: ${usuarios.length}',
                  style: TextStyle(
                    fontSize: isMobile ? 18 : 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF1E1E2C),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    itemCount: usuarios.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final u = usuarios[index];
                      final ahora = DateTime.now();
                      final vencimiento = u.planVencimiento ?? u.createdAt.add(const Duration(days: 7));
                      final diasRestantes = vencimiento.difference(ahora).inDays;
                      final bool estaVencido = ahora.isAfter(vencimiento);

                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Cabecera: Avatar, Nombre/Dueño, Chip estado y menú
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: const Color(0xFF1E1E2C).withValues(alpha: 0.08),
                                  child: const Icon(Icons.store, color: Color(0xFF1E1E2C), size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        u.nombreNegocio.isNotEmpty ? u.nombreNegocio : 'Sin Negocio',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${u.nombre} • ${u.email}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                // Estado Chip
                                _buildStatusBadge(u, estaVencido, diasRestantes),
                                // Menú de acciones
                                PopupMenuButton<String>(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                                  onSelected: (value) async {
                                    final firestore = ref.read(firestoreServiceProvider);
                                    final auth = ref.read(authServiceProvider);
                                    
                                    if (value == 'extender30') {
                                      final nuevaFecha = (estaVencido ? ahora : vencimiento).add(const Duration(days: 30));
                                      await firestore.extenderSuscripcion(u.uid, nuevaFecha, plan: 'mensual');
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Suscripción extendida por 30 días (+1 mes)')),
                                        );
                                      }
                                    } else if (value == 'extender365') {
                                      final nuevaFecha = (estaVencido ? ahora : vencimiento).add(const Duration(days: 365));
                                      await firestore.extenderSuscripcion(u.uid, nuevaFecha, plan: 'anual');
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Suscripción extendida por 1 año')),
                                        );
                                      }
                                    } else if (value == 'toggle') {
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
                                    const PopupMenuItem(
                                      value: 'extender30',
                                      child: Row(
                                        children: [
                                          Icon(Icons.add_circle_outline, color: Colors.green, size: 20),
                                          SizedBox(width: 8),
                                          Text('Extender +30 días'),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem(
                                      value: 'extender365',
                                      child: Row(
                                        children: [
                                          Icon(Icons.stars_rounded, color: Colors.amber.shade800, size: 20),
                                          const SizedBox(width: 8),
                                          const Text('Extender +1 año'),
                                        ],
                                      ),
                                    ),
                                    const PopupMenuDivider(),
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
                            const SizedBox(height: 10),
                            const Divider(height: 1),
                            const SizedBox(height: 10),
                            // Fila de Fechas y Vencimiento con Wrap para evitar overflow
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey.shade500),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Alta: ${DateFormat('dd/MM/yy HH:mm').format(u.createdAt)}',
                                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: estaVencido 
                                        ? Colors.red.shade50 
                                        : (diasRestantes <= 3 ? Colors.orange.shade50 : Colors.green.shade50),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: estaVencido 
                                          ? Colors.red.shade200 
                                          : (diasRestantes <= 3 ? Colors.orange.shade200 : Colors.green.shade200),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        estaVencido ? Icons.warning_amber_rounded : Icons.timer_outlined,
                                        size: 13,
                                        color: estaVencido 
                                            ? Colors.red.shade700 
                                            : (diasRestantes <= 3 ? Colors.orange.shade800 : Colors.green.shade700),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Vence: ${DateFormat('dd/MM/yy').format(vencimiento)} • '
                                        '${estaVencido ? "Vencido (-${-diasRestantes}d)" : "Quedan ${diasRestantes}d"}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11,
                                          color: estaVencido 
                                              ? Colors.red.shade700 
                                              : (diasRestantes <= 3 ? Colors.orange.shade800 : Colors.green.shade800),
                                        ),
                                      ),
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
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(dynamic u, bool estaVencido, int diasRestantes) {
    if (!u.activo) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.red.shade700,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Bloqueada',
          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      );
    } else if (estaVencido) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.orange.shade800,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'Vencido',
          style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
        ),
      );
    } else {
      final label = u.plan == 'prueba' ? 'Prueba' : 'Activo (${u.plan})';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.green.shade100,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: Colors.green.shade900,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
  }
}
