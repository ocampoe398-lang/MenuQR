import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sysadmin_provider.dart';
import '../../providers/categorias_provider.dart';

class SysadminDashboardScreen extends ConsumerStatefulWidget {
  const SysadminDashboardScreen({super.key});

  @override
  ConsumerState<SysadminDashboardScreen> createState() =>
      _SysadminDashboardScreenState();
}

class _SysadminDashboardScreenState
    extends ConsumerState<SysadminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'todos'; // 'todos' | 'prueba' | 'activos' | 'vencidos' | 'bloqueados'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _estaVencido(Usuario u, DateTime ahora) {
    final vencimiento =
        u.planVencimiento ?? u.createdAt.add(const Duration(days: 7));
    return ahora.isAfter(vencimiento);
  }

  String _estadoCuenta(Usuario u, DateTime ahora) {
    if (!u.activo) return 'bloqueados';
    if (_estaVencido(u, ahora)) return 'vencidos';
    if (u.plan == 'prueba') return 'prueba';
    return 'activos';
  }

  String _obtenerIniciales(String nombreNegocio, String nombreDuenio) {
    final base =
        nombreNegocio.trim().isNotEmpty ? nombreNegocio.trim() : nombreDuenio.trim();
    if (base.isEmpty) return 'MN';
    final partes = base.split(RegExp(r'\s+'));
    if (partes.length >= 2) {
      return '${partes[0][0]}${partes[1][0]}'.toUpperCase();
    }
    return base.substring(0, base.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final usuariosAsync = ref.watch(todosLosUsuariosProvider);
    final authService = ref.watch(authServiceProvider);
    final adminEmail =
        authService.usuarioActual?.email ?? 'ocampoe398@gmail.com';
    final isMobile = MediaQuery.of(context).size.width < 760;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F5F0),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          color: const Color(0xFF1E222D),
          padding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 28),
          child: SafeArea(
            child: Row(
              children: [
                const Icon(Icons.space_dashboard_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      children: [
                        const TextSpan(
                          text: 'MenuQR ',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        TextSpan(
                          text: isMobile
                              ? '• Sysadmin'
                              : '• Panel Central Sysadmin',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 17,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isMobile)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 11,
                          backgroundColor: const Color(0xFF14B8A6),
                          child: const Icon(Icons.shield_outlined,
                              size: 13, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          adminEmail,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Cerrar Sesión Administrador',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => ref.read(authServiceProvider).cerrarSesion(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: const Icon(Icons.logout_rounded,
                          color: Colors.white, size: 19),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: usuariosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (usuarios) {
          final ahora = DateTime.now();

          final totalNegocios = usuarios.length;
          final totalActivos = usuarios
              .where((u) => _estadoCuenta(u, ahora) == 'activos')
              .length;
          final totalPrueba =
              usuarios.where((u) => _estadoCuenta(u, ahora) == 'prueba').length;
          final totalVencidos = usuarios
              .where((u) => _estadoCuenta(u, ahora) == 'vencidos')
              .length;
          final totalBloqueados = usuarios
              .where((u) => _estadoCuenta(u, ahora) == 'bloqueados')
              .length;

          // Filtrado por pestaña y texto de búsqueda
          final filtrados = usuarios.where((u) {
            final estado = _estadoCuenta(u, ahora);
            final coincideFiltro =
                _selectedFilter == 'todos' || estado == _selectedFilter;

            if (!coincideFiltro) return false;
            if (_searchQuery.trim().isEmpty) return true;

            final q = _searchQuery.toLowerCase().trim();
            return u.nombreNegocio.toLowerCase().contains(q) ||
                u.nombre.toLowerCase().contains(q) ||
                u.email.toLowerCase().contains(q);
          }).toList();

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      isMobile ? 14 : 28,
                      isMobile ? 16 : 24,
                      isMobile ? 14 : 28,
                      28,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // 1. Fila de 4 tarjetas KPI
                        _buildKpiSection(
                          isMobile: isMobile,
                          total: totalNegocios,
                          activos: totalActivos,
                          enPrueba: totalPrueba,
                          vencidos: totalVencidos,
                        ),
                        const SizedBox(height: 20),

                        // 2. Barra de Búsqueda
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE4E4E7)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (val) =>
                                setState(() => _searchQuery = val),
                            style: const TextStyle(fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Buscar por negocio, dueño o email...',
                              hintStyle: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 13.5,
                              ),
                              prefixIcon: Icon(Icons.search_rounded,
                                  color: Colors.grey.shade500, size: 20),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close, size: 18),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // 3. Píldoras de Filtro Rápido
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildFilterChip(
                                  'todos', 'Todos ($totalNegocios)'),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                  'prueba', 'En Prueba ($totalPrueba)'),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                  'activos', 'Activos ($totalActivos)'),
                              const SizedBox(width: 8),
                              _buildFilterChip(
                                  'vencidos', 'Vencidos ($totalVencidos)'),
                              const SizedBox(width: 8),
                              _buildFilterChip('bloqueados',
                                  'Bloqueados ($totalBloqueados)'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // 4. Lista de Cuentas
                        if (filtrados.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFE4E4E7)),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.search_off_rounded,
                                    size: 40, color: Colors.grey.shade400),
                                const SizedBox(height: 10),
                                Text(
                                  'No se encontraron cuentas con ese criterio.',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...filtrados.map((u) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildAccountRowCard(
                                  context: context,
                                  u: u,
                                  ahora: ahora,
                                  isMobile: isMobile,
                                ),
                              )),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildKpiSection({
    required bool isMobile,
    required int total,
    required int activos,
    required int enPrueba,
    required int vencidos,
  }) {
    final cards = [
      _buildKpiCard(
        title: 'Total Negocios',
        value: '$total',
        subtitle: 'Cuentas registradas: $total',
        icon: Icons.storefront_rounded,
        iconBgColor: const Color(0xFFEEF2F6),
        iconColor: const Color(0xFF334155),
        onTap: () => setState(() => _selectedFilter = 'todos'),
      ),
      _buildKpiCard(
        title: 'Planes Activos / Pago',
        value: '$activos',
        subtitle: 'Suscripciones al día: $activos',
        icon: Icons.verified_rounded,
        iconBgColor: const Color(0xFFDCFCE7),
        iconColor: const Color(0xFF15803D),
        showCheckPill: true,
        onTap: () => setState(() => _selectedFilter = 'activos'),
      ),
      _buildKpiCard(
        title: 'En Prueba (7d)',
        value: '$enPrueba',
        subtitle: 'Período gratuito 7 días: $enPrueba',
        icon: Icons.person_add_alt_1_rounded,
        iconBgColor: const Color(0xFFCCFBF1),
        iconColor: const Color(0xFF0F766E),
        onTap: () => setState(() => _selectedFilter = 'prueba'),
      ),
      _buildKpiCard(
        title: 'Vencidos / Por Renovar',
        value: '$vencidos',
        subtitle: 'Pendientes de renovación: $vencidos',
        icon: Icons.notifications_active_outlined,
        iconBgColor: const Color(0xFFFFEDD5),
        iconColor: const Color(0xFFC2410C),
        onTap: () => setState(() => _selectedFilter = 'vencidos'),
      ),
    ];

    if (isMobile) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 10),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 10),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 14),
        Expanded(child: cards[1]),
        const SizedBox(width: 14),
        Expanded(child: cards[2]),
        const SizedBox(width: 14),
        Expanded(child: cards[3]),
      ],
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    bool showCheckPill = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4E4E7)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3F3F46),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Text(
                            value,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF18181B),
                              height: 1.1,
                            ),
                          ),
                          if (showCheckPill) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: const BoxDecoration(
                                color: Color(0xFF22C55E),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check,
                                  size: 13, color: Colors.white),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.grey.shade600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilter == key;
    return InkWell(
      borderRadius: BorderRadius.circular(30),
      onTap: () => setState(() => _selectedFilter = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE4E4E7) : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color:
                isSelected ? const Color(0xFF71717A) : const Color(0xFFD4D4D8),
            width: isSelected ? 1.3 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: const Color(0xFF27272A),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountRowCard({
    required BuildContext context,
    required Usuario u,
    required DateTime ahora,
    required bool isMobile,
  }) {
    final vencimiento =
        u.planVencimiento ?? u.createdAt.add(const Duration(days: 7));
    final bool estaVencido = ahora.isAfter(vencimiento);
    final int horasRestantes = vencimiento.difference(ahora).inHours;
    final int diasRestantes = (horasRestantes / 24).ceil();
    final int diasVencido = ahora.difference(vencimiento).inDays;

    // Progreso de la suscripción (de 0.0 a 1.0)
    final int duracionTotalDias = u.plan == 'anual'
        ? 365
        : (u.plan == 'mensual' || u.plan == 'pro' ? 30 : 7);
    final double progreso = estaVencido
        ? 1.0
        : (1.0 - (diasRestantes / duracionTotalDias)).clamp(0.12, 0.95);

    final String textoVencimiento = !u.activo
        ? 'Cuenta suspendida por admin'
        : (estaVencido
            ? (diasVencido == 0
                ? 'Venció hoy (${DateFormat('dd/MM/yy').format(vencimiento)})'
                : 'Venció el ${DateFormat('dd/MM/yy').format(vencimiento)} • hace ${diasVencido}d')
            : 'Vence: ${DateFormat('dd/MM/yy').format(vencimiento)} • Quedan ${diasRestantes}d');

    final Color progressColor = !u.activo
        ? Colors.red.shade700
        : (estaVencido
            ? const Color(0xFFEA580C)
            : (diasRestantes <= 2
                ? const Color(0xFFD97706)
                : const Color(0xFF0F766E)));

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 14 : 20,
        vertical: isMobile ? 14 : 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE4E4E7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildInitialsAvatar(u),
                    const SizedBox(width: 12),
                    Expanded(child: _buildBusinessAndOwnerInfo(context, u)),
                    _buildStatusBadge(u, estaVencido, diasRestantes),
                  ],
                ),
                const SizedBox(height: 12),
                _buildSubscriptionProgress(
                    textoVencimiento, progreso, progressColor),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildQuickExtendButton(
                        context, u, ahora, vencimiento, estaVencido),
                    const SizedBox(width: 8),
                    _buildViewMenuButton(context, u),
                    const SizedBox(width: 6),
                    _buildPopupMenu(
                        context, u, ahora, vencimiento, estaVencido),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                // Columna 1: Avatar + Nombre Negocio y Dueño
                _buildInitialsAvatar(u),
                const SizedBox(width: 14),
                Expanded(
                  flex: 4,
                  child: _buildBusinessAndOwnerInfo(context, u),
                ),
                const SizedBox(width: 20),

                // Columna 2: Barra de estado de suscripción en el centro
                Expanded(
                  flex: 3,
                  child: _buildSubscriptionProgress(
                      textoVencimiento, progreso, progressColor),
                ),
                const SizedBox(width: 24),

                // Columna 3: Píldora de estado + Botones de acción en 1 clic
                _buildStatusBadge(u, estaVencido, diasRestantes),
                const SizedBox(width: 10),
                _buildQuickExtendButton(
                    context, u, ahora, vencimiento, estaVencido),
                const SizedBox(width: 8),
                _buildViewMenuButton(context, u),
                const SizedBox(width: 8),
                _buildPopupMenu(context, u, ahora, vencimiento, estaVencido),
              ],
            ),
    );
  }

  Widget _buildInitialsAvatar(Usuario u) {
    final iniciales = _obtenerIniciales(u.nombreNegocio, u.nombre);
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        color: Color(0xFF272E3B),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        iniciales,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 14,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildBusinessAndOwnerInfo(BuildContext context, Usuario u) {
    final nombreNegocio =
        u.nombreNegocio.isNotEmpty ? u.nombreNegocio : 'Sin Nombre de Negocio';
    final duenio = u.nombre.isNotEmpty ? u.nombre : 'Sin nombre';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          nombreNegocio,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15.5,
            color: Color(0xFF18181B),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        InkWell(
          onTap: () {
            Clipboard.setData(ClipboardData(text: u.email));
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Correo copiado: ${u.email}'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: Text(
            'Dueño: $duenio • ${u.email}',
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF52525B),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildSubscriptionProgress(
    String label,
    double progress,
    Color barColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF27272A),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: const Color(0xFFE4E4E7),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(Usuario u, bool estaVencido, int diasRestantes) {
    String label;
    Color bgColor;
    Color textColor = Colors.white;

    if (!u.activo) {
      label = 'Bloqueado';
      bgColor = const Color(0xFFDC2626);
    } else if (estaVencido) {
      label = 'Vencido';
      bgColor = const Color(0xFFDF6D46);
    } else if (u.plan == 'prueba') {
      label = 'En Prueba';
      bgColor = const Color(0xFF38988E);
    } else {
      label = 'Activo (${u.plan})';
      bgColor = const Color(0xFF16A34A);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildQuickExtendButton(
    BuildContext context,
    Usuario u,
    DateTime ahora,
    DateTime vencimiento,
    bool estaVencido,
  ) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF18181B),
        side: const BorderSide(color: Color(0xFFD4D4D8)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 34),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: () async {
        final firestore = ref.read(firestoreServiceProvider);
        final nuevaFecha =
            (estaVencido ? ahora : vencimiento).add(const Duration(days: 30));
        await firestore.extenderSuscripcion(u.uid, nuevaFecha, plan: 'mensual');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Suscripción de ${u.nombreNegocio} extendida +30 días'),
            ),
          );
        }
      },
      child: const Text(
        '+30 días',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildViewMenuButton(BuildContext context, Usuario u) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF18181B),
        side: const BorderSide(color: Color(0xFFD4D4D8)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 34),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: () {
        Navigator.of(context).pushNamed('/menu/${u.uid}');
      },
      child: const Text(
        'Ver Carta',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildPopupMenu(
    BuildContext context,
    Usuario u,
    DateTime ahora,
    DateTime vencimiento,
    bool estaVencido,
  ) {
    return Container(
      height: 34,
      width: 34,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFD4D4D8)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: PopupMenuButton<String>(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF3F3F46)),
        onSelected: (value) async {
          final firestore = ref.read(firestoreServiceProvider);
          final auth = ref.read(authServiceProvider);

          if (value == 'extender30') {
            final nuevaFecha = (estaVencido ? ahora : vencimiento)
                .add(const Duration(days: 30));
            await firestore.extenderSuscripcion(u.uid, nuevaFecha,
                plan: 'mensual');
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content:
                        Text('Suscripción extendida por 30 días (+1 mes)')),
              );
            }
          } else if (value == 'extender365') {
            final nuevaFecha = (estaVencido ? ahora : vencimiento)
                .add(const Duration(days: 365));
            await firestore.extenderSuscripcion(u.uid, nuevaFecha,
                plan: 'anual');
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Suscripción extendida por 1 año')),
              );
            }
          } else if (value == 'toggle') {
            await firestore.toggleEstadoUsuario(u.uid, !u.activo);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        u.activo ? 'Cuenta bloqueada' : 'Cuenta reactivada')),
              );
            }
          } else if (value == 'reset') {
            await auth.recuperarContrasena(u.email);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text(
                        'Correo de restablecimiento enviado a ${u.email}')),
              );
            }
          } else if (value == 'delete') {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Eliminar cuenta'),
                content: Text(
                    '¿Seguro que deseas eliminar el negocio de ${u.nombre}? Perderán el acceso a su menú permanentemente.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    style:
                        ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await firestore.eliminarUsuario(u.uid);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Cuenta eliminada')),
                        );
                      }
                    },
                    child: const Text('Eliminar',
                        style: TextStyle(color: Colors.white)),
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
                Icon(Icons.stars_rounded,
                    color: Colors.amber.shade800, size: 20),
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
    );
  }
}
