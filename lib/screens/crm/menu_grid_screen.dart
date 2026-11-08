import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../providers/productos_provider.dart';
import '../../services/mercadopago_service.dart';
import '../../utils/japandi_theme.dart';
import '../../widgets/modal_pago_mercadopago.dart';
import 'categorias_screen.dart';
import 'menu_public_screen.dart';
import 'perfil_screen.dart';
import 'productos_screen.dart';
import 'qr/qr_generator_screen.dart';

class MenuGridScreen extends ConsumerWidget {
  const MenuGridScreen({super.key});

  Future<void> _confirmarCerrarSesion(
    BuildContext context,
    dynamic authService,
  ) async {
    final salir = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Querés salir de la cuenta de tu local?'),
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
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.read(authServiceProvider);
    final usuarioAuth = authService.usuarioActual;
    final perfilAsync = ref.watch(usuarioProfileProvider);
    final totalCategorias = ref.watch(totalCategoriasActivasProvider);
    final totalProductos = ref.watch(totalProductosActivosProvider);

    return perfilAsync.when(
      loading: () => const Scaffold(
        backgroundColor: JapandiColors.hinokiPaper,
        body: Center(
          child: CircularProgressIndicator(color: JapandiColors.deepMoss),
        ),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: JapandiColors.hinokiPaper,
        body: Center(child: Text('Error: $e')),
      ),
      data: (perfil) {
        // 1. Si no hay perfil en la base de datos (fue eliminado por el admin)
        if (perfil == null) {
          return _buildLockScreen(
            context,
            authService,
            Icons.delete_forever_outlined,
            'CUENTA ELIMINADA',
            'Esta cuenta ha sido eliminada permanentemente del sistema.',
          );
        }

        // 2. Si el perfil existe pero está desactivado (bloqueado por el admin)
        if (!perfil.activo) {
          return _buildLockScreen(
            context,
            authService,
            Icons.block_outlined,
            'CUENTA SUSPENDIDA',
            'Comunicate con soporte para más información.',
          );
        }

        // 3. Si la suscripción ha vencido
        final ahora = DateTime.now();
        final vencimiento =
            perfil.planVencimiento ?? perfil.createdAt.add(const Duration(days: 7));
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

        final anchoPantalla = MediaQuery.of(context).size.width;
        final usarLayoutEstudio = anchoPantalla >= 1060;

        // 4. Layout Japandi Desktop Studio (Sidebar + Centro + Celular en Vivo)
        if (usarLayoutEstudio) {
          return Scaffold(
            backgroundColor: JapandiColors.hinokiPaper,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Columna 1: Sidebar Japandi en Piedra Avena
                _buildJapandiSidebar(
                  context,
                  perfil: perfil,
                  emailFallback: usuarioAuth?.email ?? '',
                  authService: authService,
                ),

                // Columna 2: Área central de trabajo
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(32, 28, 28, 36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: _buildDashboardCenterContent(
                          context,
                          perfil: perfil,
                          emailFallback: usuarioAuth?.email ?? '',
                          diasRestantes: diasRestantes,
                          vencimiento: vencimiento,
                          totalCategorias: totalCategorias,
                          totalProductos: totalProductos,
                        ),
                      ),
                    ),
                  ),
                ),

                // Columna 3: Celular en Vivo a la derecha (Lámina 2)
                _buildLivePhonePreviewPanel(context, perfil),
              ],
            ),
          );
        }

        // 5. Layout Mobile / Tablet Japandi
        return Scaffold(
          backgroundColor: JapandiColors.hinokiPaper,
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.local_cafe_outlined,
                    size: 20, color: JapandiColors.deepMoss),
                SizedBox(width: 8),
                Text('MenuQR'),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.logout_rounded),
                tooltip: 'Cerrar sesión',
                onPressed: () => _confirmarCerrarSesion(context, authService),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                children: [
                  _buildDashboardCenterContent(
                    context,
                    perfil: perfil,
                    emailFallback: usuarioAuth?.email ?? '',
                    diasRestantes: diasRestantes,
                    vencimiento: vencimiento,
                    totalCategorias: totalCategorias,
                    totalProductos: totalProductos,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- Columna 1: Sidebar Japandi (Desktop) ---
  Widget _buildJapandiSidebar(
    BuildContext context, {
    required Usuario perfil,
    required String emailFallback,
    required dynamic authService,
  }) {
    final nombreNegocio =
        perfil.nombreNegocio.isNotEmpty ? perfil.nombreNegocio : 'Tu Negocio';

    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: JapandiColors.oatStone,
        border: Border(
          right: BorderSide(color: JapandiColors.stoneBorder),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Marca MenuQR
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: JapandiColors.deepMoss,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.local_cafe_outlined,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MenuQR',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: JapandiColors.sumiInk,
                              letterSpacing: -0.4,
                            ),
                          ),
                          Text(
                            'Gestión Gastronómica',
                            style: TextStyle(
                              fontSize: 11,
                              color: JapandiColors.bambooGray,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Tarjeta compacta del local en el Sidebar
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PerfilScreen(perfil: perfil),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: JapandiColors.ceramicWhite,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: JapandiColors.stoneBorder),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: JapandiColors.matchaSoft,
                        backgroundImage: perfil.logoUrl.isNotEmpty
                            ? NetworkImage(perfil.logoUrl)
                            : null,
                        child: perfil.logoUrl.isEmpty
                            ? const Icon(Icons.storefront_outlined,
                                size: 18, color: JapandiColors.deepMoss)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nombreNegocio,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: JapandiColors.sumiInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Row(
                              children: [
                                Icon(Icons.circle,
                                    size: 7, color: JapandiColors.deepMoss),
                                SizedBox(width: 5),
                                Text(
                                  'Carta Online',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: JapandiColors.deepMoss,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Items de navegación
              _buildSidebarItem(
                icono: Icons.grid_view_rounded,
                texto: 'Panel General',
                activo: true,
                onTap: () {},
              ),
              _buildSidebarItem(
                icono: Icons.folder_copy_outlined,
                texto: 'Categorías',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CategoriasScreen()),
                ),
              ),
              _buildSidebarItem(
                icono: Icons.restaurant_menu_rounded,
                texto: 'Productos y Precios',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProductosScreen()),
                ),
              ),
              _buildSidebarItem(
                icono: Icons.storefront_outlined,
                texto: 'Perfil del Negocio',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => PerfilScreen(perfil: perfil)),
                ),
              ),
              _buildSidebarItem(
                icono: Icons.qr_code_2_rounded,
                texto: 'Mi Código QR',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const QRGeneratorScreen()),
                ),
              ),
              _buildSidebarItem(
                icono: Icons.visibility_outlined,
                texto: 'Ver Carta Pública',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const MenuPublicScreen()),
                ),
              ),

              const Spacer(),
              const Divider(),
              const SizedBox(height: 8),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: JapandiColors.bambooGray,
                  alignment: Alignment.centerLeft,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
                onPressed: () => _confirmarCerrarSesion(context, authService),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icono,
    required String texto,
    bool activo = false,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: activo ? JapandiColors.deepMoss : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(
                  icono,
                  size: 19,
                  color: activo ? Colors.white : JapandiColors.sumiInk,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    texto,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: activo ? FontWeight.w700 : FontWeight.w600,
                      color: activo ? Colors.white : JapandiColors.sumiInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Columna 2: Contenido Central del Dashboard ---
  Widget _buildDashboardCenterContent(
    BuildContext context, {
    required Usuario perfil,
    required String emailFallback,
    required int diasRestantes,
    required DateTime vencimiento,
    required int totalCategorias,
    required int totalProductos,
  }) {
    final nombreNegocio =
        perfil.nombreNegocio.isNotEmpty ? perfil.nombreNegocio : 'Tu Negocio';
    final nombreDuenio =
        perfil.nombre.isNotEmpty ? perfil.nombre : emailFallback;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Banner de Bienvenida en Matcha Niebla + Perfil
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: JapandiColors.ceramicWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: JapandiColors.stoneBorder),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PerfilScreen(perfil: perfil),
                    ),
                  );
                },
                child: Tooltip(
                  message: 'Editar perfil y logo',
                  child: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: JapandiColors.matchaMist, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: JapandiColors.matchaSoft,
                          backgroundImage: perfil.logoUrl.isNotEmpty
                              ? NetworkImage(perfil.logoUrl)
                              : null,
                          child: perfil.logoUrl.isEmpty
                              ? const Icon(
                                  Icons.local_cafe_outlined,
                                  size: 28,
                                  color: JapandiColors.deepMoss,
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: JapandiColors.deepMoss,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: JapandiColors.ceramicWhite, width: 1.5),
                          ),
                          child: const Icon(
                            Icons.edit_outlined,
                            color: Colors.white,
                            size: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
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
                        fontFamily: kFontDisplay,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: JapandiColors.sumiInk,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Administrado por $nombreDuenio · Carta digital activa',
                      style: const TextStyle(
                        color: JapandiColors.bambooGray,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: JapandiColors.matchaSoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: JapandiColors.matchaMist),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: JapandiColors.deepMoss,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Online',
                      style: TextStyle(
                        color: JapandiColors.deepMoss,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: const Icon(Icons.settings_outlined,
                    color: JapandiColors.bambooGray),
                tooltip: 'Configurar perfil y logo',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PerfilScreen(perfil: perfil),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        // Aviso si falta configurar el número obligatorio de WhatsApp en el perfil
        if (perfil.whatsappNumero.trim().isEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              color: JapandiColors.matchaSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: JapandiColors.matchaMist),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: JapandiColors.deepMoss,
                  size: 20,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Agregá tu número de WhatsApp en Perfil del Negocio para habilitar el botón "Solicitar" y el contacto directo en tu carta.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: JapandiColors.sumiInk,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: JapandiColors.ceramicWhite,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PerfilScreen(perfil: perfil),
                      ),
                    );
                  },
                  child: const Text('Completar WhatsApp'),
                ),
              ],
            ),
          ),
        ],

        // 2. Banner de Período de Prueba Activo (en Yuzu / Sakura Japandi)
        if (perfil.plan == 'prueba' || perfil.plan == 'free') ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: diasRestantes <= 5
                  ? JapandiColors.sakuraSoft
                  : JapandiColors.yuzuSoft,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: diasRestantes <= 5
                    ? JapandiColors.sakuraClay
                    : JapandiColors.yuzuCream,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.hourglass_bottom_rounded,
                  color: JapandiColors.sumiInk,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Período de prueba activo',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: JapandiColors.sumiInk,
                        ),
                      ),
                      Text(
                        diasRestantes <= 0
                            ? 'Tu prueba concluye hoy.'
                            : 'Te quedan $diasRestantes días de prueba gratuita (vence el ${DateFormat('dd/MM/yyyy').format(vencimiento)}).',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: JapandiColors.bambooGray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: JapandiColors.deepMoss,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onPressed: () => _mostrarModalSuscripcion(context, perfil),
                  child: const Text('Suscribirse'),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 20),

        // 3. Las 3 Métricas Pasteles Japandi (Matcha, Yuzu, Sakura)
        LayoutBuilder(
          builder: (context, constraints) {
            final esCompacto = constraints.maxWidth < 520;
            if (esCompacto) {
              return Row(
                children: [
                  Expanded(
                    child: _buildPastelMetricCard(
                      icono: Icons.restaurant_menu_rounded,
                      bg: JapandiColors.matchaSoft,
                      border: JapandiColors.matchaMist,
                      valor: '$totalProductos',
                      titulo: 'Productos activos',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPastelMetricCard(
                      icono: Icons.folder_copy_outlined,
                      bg: JapandiColors.yuzuSoft,
                      border: JapandiColors.yuzuCream,
                      valor: '$totalCategorias',
                      titulo: 'Categorías',
                    ),
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(
                  child: _buildPastelMetricCard(
                    icono: Icons.restaurant_menu_rounded,
                    bg: JapandiColors.matchaSoft,
                    border: JapandiColors.matchaMist,
                    valor: '$totalProductos',
                    titulo: 'Productos activos',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildPastelMetricCard(
                    icono: Icons.folder_copy_outlined,
                    bg: JapandiColors.yuzuSoft,
                    border: JapandiColors.yuzuCream,
                    valor: '$totalCategorias',
                    titulo: 'Categorías ordenadas',
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildPastelMetricCard(
                    icono: Icons.qr_code_scanner_rounded,
                    bg: JapandiColors.sakuraSoft,
                    border: JapandiColors.sakuraClay,
                    valor: 'Activo',
                    titulo: 'Estado del Menú QR',
                  ),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 28),

        const Row(
          children: [
            Text(
              'Gestión de tu Carta Digital',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: JapandiColors.sumiInk,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 4. Grilla de Tarjetas de Acción Japandi
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth > 560 ? 2 : 1;
            return GridView.count(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: crossAxisCount == 2 ? 2.35 : 2.9,
              children: [
                _buildJapandiActionCard(
                  icono: Icons.restaurant_menu_rounded,
                  pastelBg: JapandiColors.matchaSoft,
                  titulo: 'Productos y Precios',
                  subtitulo:
                      'Cargá platos, cambiá precios en 1 clic y reordená con ☰',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProductosScreen()),
                  ),
                ),
                _buildJapandiActionCard(
                  icono: Icons.folder_copy_outlined,
                  pastelBg: JapandiColors.yuzuSoft,
                  titulo: 'Categorías del Menú',
                  subtitulo:
                      'Creá, ocultá o arrastrá secciones para ordenar tu carta',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CategoriasScreen()),
                  ),
                ),
                _buildJapandiActionCard(
                  icono: Icons.qr_code_2_rounded,
                  pastelBg: JapandiColors.sakuraSoft,
                  titulo: 'Código QR para Mesas',
                  subtitulo:
                      'Descargá en PDF o PNG listo para imprimir en tu local',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const QRGeneratorScreen()),
                  ),
                ),
                _buildJapandiActionCard(
                  icono: Icons.storefront_outlined,
                  pastelBg: JapandiColors.oatStone,
                  titulo: 'Perfil del Negocio',
                  subtitulo: 'Actualizá el logo y el nombre de tu cafetería',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PerfilScreen(perfil: perfil),
                    ),
                  ),
                ),
                _buildJapandiActionCard(
                  icono: Icons.visibility_outlined,
                  pastelBg: JapandiColors.matchaSoft,
                  titulo: 'Ver Carta Pública',
                  subtitulo:
                      'Abrí la vista exacta que escanean tus clientes en la mesa',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MenuPublicScreen()),
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),

        // 5. Selector de Diseño de Carta Pública (4 estilos en 1 clic)
        _buildCartaThemeSelectorSection(context, perfil),
      ],
    );
  }

  Future<void> _cambiarTemaCartaRapido(
    BuildContext context,
    String uid,
    String nuevoTemaId,
  ) async {
    try {
      await ProviderScope.containerOf(context, listen: false)
          .read(firestoreServiceProvider)
          .actualizarPerfil(
            uid: uid,
            temaCarta: nuevoTemaId,
          );
      if (context.mounted) {
        final nombreTema = CartaThemePalette.fromId(nuevoTemaId).nombre;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Estilo de carta actualizado a "$nombreTema"'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cambiar estilo: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    }
  }

  Widget _buildCartaThemeSelectorSection(BuildContext context, Usuario perfil) {
    final temaActual =
        perfil.temaCarta.isNotEmpty ? perfil.temaCarta : 'estandar';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: JapandiColors.ceramicWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JapandiColors.stoneBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: JapandiColors.matchaSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.style_outlined,
                  size: 18,
                  color: JapandiColors.deepMoss,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Diseño de tu Carta Pública',
                      style: TextStyle(
                        fontFamily: kFontDisplay,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: JapandiColors.sumiInk,
                      ),
                    ),
                    Text(
                      'Cambiá en 1 clic la estética que ven tus clientes al escanear el QR',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: JapandiColors.bambooGray,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: CartaThemePalette.todos.map((tema) {
              final activo = temaActual == tema.id;
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () =>
                    _cambiarTemaCartaRapido(context, perfil.uid, tema.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 168,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: activo
                        ? JapandiColors.matchaSoft.withValues(alpha: 0.6)
                        : JapandiColors.hinokiPaper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: activo
                          ? JapandiColors.deepMoss
                          : JapandiColors.stoneBorder,
                      width: activo ? 1.8 : 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: tema.background,
                              shape: BoxShape.circle,
                              border: Border.all(color: tema.border),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: tema.accentPrimary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          if (tema.esShibuya) ...[
                            const SizedBox(width: 5),
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: tema.accentSecondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: tema.accentHighlight,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                          const Spacer(),
                          Icon(
                            activo
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            size: 16,
                            color: activo
                                ? JapandiColors.deepMoss
                                : JapandiColors.mutedStone,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        tema.nombre,
                        style: const TextStyle(
                          fontFamily: kFontDisplay,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: JapandiColors.sumiInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tema.subtitulo,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: JapandiColors.bambooGray,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // --- Columna 3: Celular en Vivo a la Derecha (Lámina 2) ---
  Widget _buildLivePhonePreviewPanel(BuildContext context, Usuario perfil) {
    final temaActual =
        perfil.temaCarta.isNotEmpty ? perfil.temaCarta : 'estandar';

    return Container(
      width: 382,
      decoration: const BoxDecoration(
        color: JapandiColors.oatStone,
        border: Border(
          left: BorderSide(color: JapandiColors.stoneBorder),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.smartphone_rounded,
                      size: 17, color: JapandiColors.deepMoss),
                  SizedBox(width: 6),
                  Text(
                    'Vista Previa en Vivo',
                    style: TextStyle(
                      fontFamily: kFontDisplay,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: JapandiColors.sumiInk,
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MenuPublicScreen()),
                  );
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: const Text(
                  'Expandir',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Barra rápida para alternar entre los 4 estilos de Carta en tiempo real
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: CartaThemePalette.todos.map((tema) {
                final sel = temaActual == tema.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () =>
                        _cambiarTemaCartaRapido(context, perfil.uid, tema.id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: sel
                            ? JapandiColors.deepMoss
                            : JapandiColors.ceramicWhite,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sel
                              ? JapandiColors.deepMoss
                              : JapandiColors.stoneBorder,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: tema.accentPrimary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                                width: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            tema.nombre,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: sel ? Colors.white : JapandiColors.sumiInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),

          // Marco físico de iPhone con la Carta Pública embebida en tiempo real
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: JapandiColors.sumiInk,
                borderRadius: BorderRadius.circular(38),
                boxShadow: [
                  BoxShadow(
                    color: JapandiColors.sumiInk.withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(9),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: const MenuPublicScreen(embebidoEnPreview: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastelMetricCard({
    required IconData icono,
    required Color bg,
    required Color border,
    required String valor,
    required String titulo,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: JapandiColors.ceramicWhite,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: JapandiColors.deepMoss, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: JapandiColors.sumiInk,
                  ),
                ),
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: JapandiColors.bambooGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJapandiActionCard({
    required IconData icono,
    required Color pastelBg,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return Material(
      color: JapandiColors.ceramicWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: JapandiColors.stoneBorder),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: pastelBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: JapandiColors.deepMoss, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: JapandiColors.sumiInk,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitulo,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: JapandiColors.bambooGray,
                        height: 1.3,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: JapandiColors.mutedStone,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLockScreen(
    BuildContext context,
    dynamic authService,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: JapandiColors.terracottaError, size: 72),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: JapandiColors.sumiInk,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: JapandiColors.bambooGray),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => authService.cerrarSesion(),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Cerrar Sesión'),
              ),
            ],
          ),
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
      backgroundColor: JapandiColors.hinokiPaper,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: JapandiColors.ceramicWhite,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: JapandiColors.stoneBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: JapandiColors.yuzuSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_clock_rounded,
                      size: 48,
                      color: JapandiColors.deepMoss,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    '¡Tu período de prueba ha finalizado!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: JapandiColors.sumiInk,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Esperamos que hayas disfrutado de MenuQR en ${perfil.nombreNegocio.isNotEmpty ? perfil.nombreNegocio : "tu negocio"}. '
                    'Para continuar administrando tus productos, actualizando precios y manteniendo tu carta digital activa para tus clientes, activá tu suscripción.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: JapandiColors.bambooGray,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: JapandiColors.matchaSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: JapandiColors.matchaMist),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Plan Full Negocio',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: JapandiColors.deepMoss,
                              ),
                            ),
                            Text(
                              '\$${MercadoPagoService.precioMensual.toInt()} / mes',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: JapandiColors.sumiInk,
                              ),
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        _buildPaywallBenefit('Menú QR digital ilimitado'),
                        _buildPaywallBenefit(
                            'Cambios de precios y platos en tiempo real'),
                        _buildPaywallBenefit(
                            'Compatible con celulares, tablets y PC'),
                        _buildPaywallBenefit('Soporte técnico directo'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: () =>
                          _mostrarModalSuscripcion(context, perfil),
                      icon: const Icon(Icons.credit_card_rounded),
                      label: const Text(
                        'ACTIVAR SUSCRIPCIÓN',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => authService.cerrarSesion(),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Cerrar Sesión'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPaywallBenefit(String texto) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              size: 16, color: JapandiColors.deepMoss),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 13.5,
                color: JapandiColors.sumiInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _mostrarModalSuscripcion(BuildContext context, Usuario perfil) {
    ModalPagoMercadoPago.mostrar(context, perfil);
  }
}
