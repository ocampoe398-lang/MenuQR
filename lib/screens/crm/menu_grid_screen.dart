import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../providers/productos_provider.dart';
import '../../services/mercadopago_service.dart';
import '../../widgets/modal_pago_mercadopago.dart';
import 'categorias_screen.dart';
import 'productos_screen.dart';
import 'qr/qr_generator_screen.dart';
import 'menu_public_screen.dart';

class MenuGridScreen extends ConsumerWidget {
  const MenuGridScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.read(authServiceProvider);
    final usuarioAuth = authService.usuarioActual;
    final perfilAsync = ref.watch(usuarioProfileProvider);
    final totalCategorias = ref.watch(totalCategoriasActivasProvider);
    final totalProductos = ref.watch(totalProductosActivosProvider);

    return perfilAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, st) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (perfil) {
        // 1. Si no hay perfil en la base de datos (fue eliminado por el admin)
        if (perfil == null) {
          return _buildLockScreen(
            context, 
            authService, 
            Icons.delete_forever, 
            'CUENTA ELIMINADA', 
            'Esta cuenta ha sido eliminada permanentemente del sistema.',
          );
        }

        // 2. Si el perfil existe pero está desactivado (bloqueado por el admin)
        if (!perfil.activo) {
          return _buildLockScreen(
            context, 
            authService, 
            Icons.block, 
            'CUENTA SUSPENDIDA', 
            'Comunícate con soporte para más información.',
          );
        }

        // 3. Si la suscripción ha vencido (período de prueba o mensual expirado)
        final ahora = DateTime.now();
        final vencimiento = perfil.planVencimiento ?? perfil.createdAt.add(const Duration(days: 7));
        final bool estaVencido = ahora.isAfter(vencimiento);
        final int diasRestantes = vencimiento.difference(ahora).inDays;

        if (estaVencido) {
          return _buildPaywallScreen(
            context,
            authService,
            perfil,
            vencimiento,
          );
        }

        // 4. Si todo está en orden, mostramos el Dashboard normal
        return Scaffold(
      backgroundColor: const Color(0xFFF9FAF8),
      appBar: AppBar(
        title: const Text(
          'MenuQR — Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              final salir = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Cerrar sesión'),
                  content: const Text('¿Querés salir de tu cuenta?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Salir'),
                    ),
                  ],
                ),
              );
              if (salir == true) {
                await authService.cerrarSesion();
                if (context.mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
                }
              }
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            children: [
              // Header del Comercio
              perfilAsync.when(
                loading: () => const Center(child: LinearProgressIndicator()),
                error: (_, __) => const SizedBox.shrink(),
                data: (perfil) {
                  final nombreNegocio = perfil?.nombreNegocio.isNotEmpty == true
                      ? perfil!.nombreNegocio
                      : 'Tu Negocio';
                  final nombreDuenio = perfil?.nombre.isNotEmpty == true
                      ? perfil!.nombre
                      : (usuarioAuth?.email ?? '');

                  return Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor:
                                Theme.of(context).colorScheme.primaryContainer,
                            child: Icon(
                              Icons.restaurant,
                              size: 32,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombreNegocio,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Administrado por $nombreDuenio',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.green.shade200),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  size: 16,
                                  color: Colors.green.shade700,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Online',
                                  style: TextStyle(
                                    color: Colors.green.shade800,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // Banner de Período de Prueba Activo
              if (perfil.plan == 'prueba' || perfil.plan == 'free') ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: diasRestantes <= 5 ? Colors.orange.shade50 : Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: diasRestantes <= 5 ? Colors.orange.shade300 : Colors.amber.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        color: diasRestantes <= 5 ? Colors.orange.shade800 : Colors.amber.shade900,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Período de prueba activo',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: diasRestantes <= 5 ? Colors.orange.shade900 : Colors.amber.shade900,
                              ),
                            ),
                            Text(
                              diasRestantes <= 0
                                  ? 'Tu prueba concluye hoy.'
                                  : 'Te quedan $diasRestantes días de prueba gratuita (vence el ${DateFormat('dd/MM/yyyy').format(vencimiento)}).',
                              style: TextStyle(
                                fontSize: 12,
                                color: diasRestantes <= 5 ? Colors.orange.shade800 : Colors.amber.shade900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          backgroundColor: diasRestantes <= 5 ? Colors.orange.shade700 : Colors.amber.shade800,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => _mostrarModalSuscripcion(context, perfil),
                        child: const Text('Suscribirse'),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Métricas rápidas
              Row(
                children: [
                  Expanded(
                    child: _buildMetricCard(
                      context,
                      icon: Icons.category,
                      color: Colors.blue,
                      valor: '$totalCategorias',
                      titulo: 'Categorías activas',
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildMetricCard(
                      context,
                      icon: Icons.fastfood,
                      color: Colors.orange,
                      valor: '$totalProductos',
                      titulo: 'Platos / Productos',
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              const Text(
                'Gestión del Menú',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Grid de Tarjetas de Navegación
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth > 600 ? 2 : 1;
                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: crossAxisCount == 2 ? 2.2 : 2.6,
                    children: [
                      _buildActionCard(
                        context,
                        icon: Icons.category_outlined,
                        color: const Color(0xFF2E7D32),
                        titulo: 'Categorías',
                        subtitulo: 'Creá y organizá las secciones de tu carta',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CategoriasScreen(),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        icon: Icons.lunch_dining_outlined,
                        color: Colors.deepOrange,
                        titulo: 'Productos y Precios',
                        subtitulo: 'Cargar platos, fotos, precios y disponibilidad',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProductosScreen(),
                            ),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        icon: Icons.qr_code_2,
                        color: Colors.indigo,
                        titulo: 'Código QR para Mesas',
                        subtitulo: 'Descargá e imprimí el QR para que tus clientes escaneen',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const QRGeneratorScreen()),
                          );
                        },
                      ),
                      _buildActionCard(
                        context,
                        icon: Icons.public,
                        color: Colors.teal,
                        titulo: 'Ver Menú Público',
                        subtitulo: 'Vista previa en tiempo real de cómo lo ven tus clientes',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const MenuPublicScreen()),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildLockScreen(BuildContext context, authService, IconData icon, String title, String subtitle) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.red, size: 80),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(subtitle),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => authService.cerrarSesion(),
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar Sesión'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaywallScreen(
    BuildContext context,
    dynamic authService,
    Usuario perfil,
    DateTime vencimiento,
  ) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF8),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 550),
            child: Card(
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lock_clock_rounded,
                        size: 56,
                        color: Colors.amber.shade800,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      '¡Tu período de prueba ha finalizado!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E1E2C),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Esperamos que hayas disfrutado de MenuQR en ${perfil.nombreNegocio.isNotEmpty ? perfil.nombreNegocio : "tu negocio"}. '
                      'Para continuar administrando tus productos, actualizando precios y manteniendo tu carta digital activa para tus clientes, activa tu suscripción.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Plan Full Negocio',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                              Text(
                                '\$${MercadoPagoService.precioMensual.toInt()} / mes',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: Colors.green.shade900,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          _buildPaywallBenefit('Menú QR digital ilimitado'),
                          _buildPaywallBenefit('Cambios de precios y platos en tiempo real'),
                          _buildPaywallBenefit('Compatible con celulares, tablets y PC'),
                          _buildPaywallBenefit('Soporte técnico directo'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => _mostrarModalSuscripcion(context, perfil),
                        icon: const Icon(Icons.credit_card),
                        label: const Text(
                          'ACTIVAR SUSCRIPCIÓN',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => authService.cerrarSesion(),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Cerrar Sesión'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaywallBenefit(String texto) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 16, color: Color(0xFF2E7D32)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarModalSuscripcion(BuildContext context, Usuario perfil) {
    ModalPagoMercadoPago.mostrar(context, perfil);
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String valor,
    required String titulo,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    valor,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitulo,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey.shade400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
