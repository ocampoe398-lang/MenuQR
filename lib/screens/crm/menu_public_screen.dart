import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/categoria.dart';
import '../../models/producto.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../providers/productos_provider.dart';
import '../../utils/formato.dart';
import '../../utils/japandi_theme.dart';

class MenuPublicScreen extends ConsumerStatefulWidget {
  final String? uid;
  final bool embebidoEnPreview;

  const MenuPublicScreen({
    super.key,
    this.uid,
    this.embebidoEnPreview = false,
  });

  @override
  ConsumerState<MenuPublicScreen> createState() => _MenuPublicScreenState();
}

class _MenuPublicScreenState extends ConsumerState<MenuPublicScreen> {
  String? _filtroCategoriaId;
  String _busqueda = '';
  bool _mostrarBuscador = false;
  bool _mostrarWifi = false;
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _toggleBuscador() {
    setState(() {
      _mostrarBuscador = !_mostrarBuscador;
      if (!_mostrarBuscador) {
        _searchCtrl.clear();
        _busqueda = '';
      }
    });
    if (_mostrarBuscador) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  Future<void> _abrirEnlaceExterno(
    String rawUrl, {
    bool esInstagram = false,
  }) async {
    String limpio = rawUrl.trim();
    if (limpio.isEmpty) return;

    if (esInstagram) {
      if (limpio.startsWith('@')) {
        limpio = 'https://instagram.com/${limpio.substring(1)}';
      } else if (!limpio.startsWith('http://') &&
          !limpio.startsWith('https://')) {
        if (limpio.contains('instagram.com')) {
          limpio = 'https://$limpio';
        } else {
          limpio = 'https://instagram.com/$limpio';
        }
      }
    } else {
      if (!limpio.startsWith('http://') && !limpio.startsWith('https://')) {
        limpio = 'https://$limpio';
      }
    }

    final uri = Uri.tryParse(limpio);
    if (uri == null) return;

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir el enlace')),
        );
      }
    }
  }

  Future<void> _abrirWhatsApp({
    required String numeroRaw,
    required String nombreNegocio,
    Producto? producto,
  }) async {
    final digitos = numeroRaw
        .replaceAll(RegExp(r'[^0-9]'), '')
        .replaceFirst(RegExp(r'^0+'), '');

    if (digitos.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Este local aún no configuró su número de WhatsApp en su perfil.',
            ),
          ),
        );
      }
      return;
    }

    final String mensaje = producto != null
        ? '¡Hola $nombreNegocio! Quería solicitar: *${producto.nombre}* (${formatPrecio(producto.precioEnCentavos)}).'
        : '¡Hola $nombreNegocio! Estuve viendo su carta digital y quería hacerles una consulta.';

    final uri = Uri.parse(
      'https://wa.me/$digitos?text=${Uri.encodeComponent(mensaje)}',
    );

    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir WhatsApp')),
        );
      }
    }
  }

  void _mostrarDetallePlato(
    BuildContext context,
    Producto prod,
    String nombreCategoria,
    CartaThemePalette tema, {
    required String whatsappNumero,
    required String nombreNegocio,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
            maxWidth: 480,
          ),
          decoration: BoxDecoration(
            color: tema.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: tema.border, width: tema.borderWidth),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle superior accesible
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 10),
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tema.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),

                // Imagen de portada si tiene foto
                if (prod.fotoUrl.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Container(
                            height: 240,
                            width: double.infinity,
                            color: tema.surfaceAlt,
                            child: Image.network(
                              prod.fotoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                child: Icon(
                                  Icons.local_cafe_outlined,
                                  size: 48,
                                  color: tema.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: tema.surface.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: tema.border,
                                width: tema.borderWidth,
                              ),
                            ),
                            child: Text(
                              nombreCategoria.toUpperCase(),
                              style: TextStyle(
                                fontFamily: kFontBody,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                                color: tema.accentPrimary,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.65),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.of(ctx).pop(),
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 4, 14, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildEditorialBadge(
                          icono: Icons.local_cafe_outlined,
                          texto: nombreCategoria.toUpperCase(),
                          bg: tema.surfaceAlt,
                          border: tema.border,
                          textColor: tema.textPrimary,
                        ),
                        IconButton(
                          tooltip: 'Cerrar ficha',
                          icon: Icon(
                            Icons.close_rounded,
                            color: tema.textPrimary,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),

                // Cuerpo editorial de la ficha
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildEditorialBadge(
                            icono: Icons.spa_outlined,
                            texto: 'Elaboración de la casa',
                            bg: tema.surfaceAlt,
                            border: tema.border,
                            textColor: tema.textPrimary,
                          ),
                          _buildEditorialBadge(
                            icono: Icons.verified_outlined,
                            texto: 'Disponible en salón',
                            bg: tema.accentHighlight,
                            border: tema.border,
                            textColor: tema.onAccentHighlight,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Título y Precio Tabular
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              prod.nombre,
                              style: TextStyle(
                                fontFamily: kFontDisplay,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: tema.textPrimary,
                                letterSpacing: -0.4,
                                height: 1.18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: tema.accentPrimary,
                              borderRadius: BorderRadius.circular(12),
                              border: tema.esShibuya
                                  ? Border.all(
                                      color: tema.border,
                                      width: tema.borderWidth,
                                    )
                                  : null,
                            ),
                            child: Text(
                              formatPrecio(prod.precioEnCentavos),
                              style: TextStyle(
                                fontFamily: kFontBody,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: tema.onAccentPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (prod.descripcion.trim().isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          prod.descripcion,
                          style: TextStyle(
                            fontFamily: kFontBody,
                            fontSize: 15,
                            color: tema.textSecondary,
                            height: 1.52,
                          ),
                        ),
                      ],

                      const SizedBox(height: 22),

                      // Nota de accesibilidad y servicio en mesa
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: tema.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tema.border,
                            width: tema.borderWidth,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.room_service_outlined,
                              size: 19,
                              color: tema.accentPrimary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Consultá con nuestro equipo por opciones sin TACC, leches vegetales o puntos de cocción.',
                                style: TextStyle(
                                  fontFamily: kFontBody,
                                  fontSize: 12.5,
                                  color: tema.textSecondary,
                                  height: 1.38,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Botón grande "Solicitar" por WhatsApp en la tarjeta seleccionada (sin precio repetido y con verde mate accesible WCAG AAA)
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF1F7A4C),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: tema.esShibuya
                                  ? BorderSide(
                                      color: tema.border,
                                      width: tema.borderWidth,
                                    )
                                  : BorderSide.none,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _abrirWhatsApp(
                              numeroRaw: whatsappNumero,
                              nombreNegocio: nombreNegocio,
                              producto: prod,
                            );
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CustomPaint(
                                  painter: _WhatsAppLogoPainter(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Solicitar',
                                style: TextStyle(
                                  fontFamily: kFontDisplay,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.25,
                                ),
                              ),
                            ],
                          ),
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
    );
  }

  /// Botón flotante circular de WhatsApp (solo ícono, compacto y con verde mate accesible) en la esquina inferior derecha.
  Widget _buildFloatingWhatsAppButton({
    required CartaThemePalette tema,
    required String whatsappNumero,
    required String nombreNegocio,
  }) {
    return Semantics(
      button: true,
      label: 'Contactar por WhatsApp con $nombreNegocio',
      child: Tooltip(
        message: 'Contactar por WhatsApp',
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: tema.esOscuro ? 0.38 : 0.18,
                ),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: const Color(0xFF1F7A4C),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => _abrirWhatsApp(
                numeroRaw: whatsappNumero,
                nombreNegocio: nombreNegocio,
              ),
              child: Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: tema.esShibuya
                      ? Border.all(color: tema.border, width: tema.borderWidth)
                      : Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                          width: 1.4,
                        ),
                ),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 24,
                  height: 24,
                  child: CustomPaint(
                    painter: _WhatsAppLogoPainter(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEditorialBadge({
    required IconData icono,
    required String texto,
    required Color bg,
    required Color border,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 13, color: textColor),
          const SizedBox(width: 5),
          Text(
            texto,
            style: TextStyle(
              fontFamily: kFontBody,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: textColor,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoriasAsync = widget.uid != null
        ? ref.watch(categoriasClienteProvider(widget.uid!))
        : ref.watch(categoriasProvider);

    final productosAsync = widget.uid != null
        ? ref.watch(productosClienteProvider(widget.uid!))
        : ref.watch(productosProvider);

    final perfilAsync = widget.uid != null
        ? ref.watch(perfilRestaurantePublicoProvider(widget.uid!))
        : ref.watch(usuarioProfileProvider);

    final perfil = perfilAsync.value;
    final tema = CartaThemePalette.fromId(perfil?.temaCarta);

    // Validación de estado comercial (solo para comensales reales con uid)
    if (widget.uid != null && perfilAsync.hasValue) {
      if (perfil == null || !perfil.activo) {
        return _buildMenuPausadoScreen(
          titulo: 'Menú No Disponible',
          mensaje:
              'Este establecimiento ha pausado su carta digital temporalmente. Por favor consultá con el personal del local.',
          tema: tema,
        );
      }

      final ahora = DateTime.now();
      final vencimiento = perfil.planVencimiento ??
          perfil.createdAt.add(const Duration(days: 7));
      if (ahora.isAfter(vencimiento)) {
        return _buildMenuPausadoScreen(
          titulo: 'Carta Digital en Pausa',
          mensaje:
              'La carta digital de este local se encuentra temporalmente en pausa. Consultá con el personal de mesa.',
          tema: tema,
        );
      }
    }

    // Solo categorías activas
    final List<Categoria> categorias =
        (categoriasAsync.value ?? []).where((c) => c.activa).toList();

    final Map<String, String> mapaNombresCat = {
      for (final c in categorias) c.id: c.nombre,
    };

    // Solo productos disponibles + filtro de búsqueda
    final String query = _busqueda.trim().toLowerCase();
    final List<Producto> todosDisponibles =
        (productosAsync.value ?? []).where((p) => p.disponible).toList();

    final List<Producto> productos = todosDisponibles.where((p) {
      if (query.isEmpty) return true;
      return p.nombre.toLowerCase().contains(query) ||
          p.descripcion.toLowerCase().contains(query);
    }).toList();

    // Agrupar productos por categoría
    final Map<String, List<Producto>> productosPorCategoria = {};
    for (final p in productos) {
      productosPorCategoria.putIfAbsent(p.categoriaId, () => []).add(p);
    }

    // Selección de destacados para el Carrusel de Pósters (Opción A)
    final List<Producto> recomendadosConFoto = todosDisponibles
        .where((p) =>
            p.fotoUrl.trim().isNotEmpty &&
            mapaNombresCat.containsKey(p.categoriaId))
        .take(6)
        .toList();

    final categoriasFiltradas = _filtroCategoriaId == null
        ? categorias
        : categorias.where((c) => c.id == _filtroCategoriaId).toList();

    final nombreNegocio = (perfil?.nombreNegocio.isNotEmpty == true)
        ? perfil!.nombreNegocio
        : 'Carta Digital';

    final logoUrl = perfil?.logoUrl ?? '';
    final eslogan = perfil?.eslogan ?? '';
    final instagramUrl = perfil?.instagramUrl ?? '';
    final mapsUrl = perfil?.mapsUrl ?? '';
    final wifiRed = perfil?.wifiRed ?? '';
    final wifiPassword = perfil?.wifiPassword ?? '';
    final whatsappNumero = perfil?.whatsappNumero ?? '';

    return Scaffold(
      backgroundColor: tema.background,
      floatingActionButton: _buildFloatingWhatsAppButton(
        tema: tema,
        whatsappNumero: whatsappNumero,
        nombreNegocio: nombreNegocio,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      body: Center(
        // AGENTS.md §7: Menú público centrado con max-width 480px
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            decoration: BoxDecoration(
              color: tema.background,
              border: Border.symmetric(
                vertical: BorderSide(
                  color: tema.border.withValues(alpha: 0.7),
                  width: tema.borderWidth,
                ),
              ),
            ),
            child: CustomScrollView(
              slivers: [
                // 1. CABECERA EDITORIAL ASIMÉTRICA (Con Logo, Título Outfit, Eslogan y Botones)
                SliverToBoxAdapter(
                  child: _buildAsymmetricEditorialHeader(
                    context,
                    tema: tema,
                    nombreNegocio: nombreNegocio,
                    logoUrl: logoUrl,
                    eslogan: eslogan,
                    instagramUrl: instagramUrl,
                    mapsUrl: mapsUrl,
                    wifiRed: wifiRed,
                    wifiPassword: wifiPassword,
                    esPreview: widget.uid == null && !widget.embebidoEnPreview,
                    totalPlatos: todosDisponibles.length,
                  ),
                ),

                // 2. BARRA STICKY DE CATEGORÍAS NUMERADAS CON BLUR
                if (categorias.isNotEmpty)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _StickyCategoryBarDelegate(
                      tema: tema,
                      categorias: categorias,
                      filtroActualId: _filtroCategoriaId,
                      productosPorCategoria: productosPorCategoria,
                      onSelectCategoria: (id) {
                        setState(() => _filtroCategoriaId = id);
                      },
                    ),
                  ),

                // 3. CARRUSEL DE PÓSTERS "RECOMENDADOS DE HOY"
                if (_filtroCategoriaId == null &&
                    query.isEmpty &&
                    recomendadosConFoto.length >= 2)
                  SliverToBoxAdapter(
                    child: _buildHeroPosterCarousel(
                      context,
                      tema: tema,
                      recomendados: recomendadosConFoto,
                      mapaNombresCat: mapaNombresCat,
                      whatsappNumero: whatsappNumero,
                      nombreNegocio: nombreNegocio,
                    ),
                  ),

                // 4. CONTENIDO PRINCIPAL DE CATEGORÍAS (Fusión A + B)
                if (categoriasAsync.isLoading || productosAsync.isLoading)
                  SliverFillRemaining(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: tema.accentPrimary,
                      ),
                    ),
                  )
                else if (categorias.isEmpty || productos.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildEmptyMenuState(query, tema),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final cat = categoriasFiltradas[index];
                          final items = productosPorCategoria[cat.id] ?? [];
                          if (items.isEmpty) return const SizedBox.shrink();

                          // Índice editorial real (01, 02, 03...)
                          final catIndex = categorias.indexOf(cat) + 1;
                          final numEditorial =
                              catIndex.toString().padLeft(2, '0');

                          final itemsConFoto = items
                              .where((p) => p.fotoUrl.trim().isNotEmpty)
                              .toList();
                          final itemsSinFoto = items
                              .where((p) => p.fotoUrl.trim().isEmpty)
                              .toList();

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Divisor Editorial Numerado
                              _buildEditorialSectionHeader(
                                tema: tema,
                                numero: numEditorial,
                                titulo: cat.nombre,
                                cantidad: items.length,
                              ),

                              // Dynamic Bento Grid para platos CON foto
                              if (itemsConFoto.isNotEmpty) ...[
                                _buildPanoramicHeroCard(
                                  context,
                                  tema: tema,
                                  prod: itemsConFoto.first,
                                  nombreCategoria: cat.nombre,
                                  whatsappNumero: whatsappNumero,
                                  nombreNegocio: nombreNegocio,
                                ),
                                if (itemsConFoto.length > 1)
                                  _buildBentoSquareGrid2x2(
                                    context,
                                    tema: tema,
                                    platos: itemsConFoto.skip(1).toList(),
                                    nombreCategoria: cat.nombre,
                                    whatsappNumero: whatsappNumero,
                                    nombreNegocio: nombreNegocio,
                                  ),
                              ],

                              // "Ticket de Cata / Barra Clásica" para ítems SIN foto
                              if (itemsSinFoto.isNotEmpty)
                                _buildSpecialtyTastingTicket(
                                  context,
                                  tema: tema,
                                  itemsSinFoto: itemsSinFoto,
                                  nombreCategoria: cat.nombre,
                                  tieneFotosArriba: itemsConFoto.isNotEmpty,
                                  whatsappNumero: whatsappNumero,
                                  nombreNegocio: nombreNegocio,
                                ),

                              const SizedBox(height: 12),
                            ],
                          );
                        },
                        childCount: categoriasFiltradas.length,
                      ),
                    ),
                  ),

                // 5. FOOTER OBLIGATORIO DE DISTRIBUCIÓN (AGENTS.md §1)
                SliverToBoxAdapter(
                  child: _buildViralFooter(context, tema),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 1. CABECERA EDITORIAL ASIMÉTRICA (Con Logo siempre visible + Syne Display)
  // ===========================================================================
  Widget _buildAsymmetricEditorialHeader(
    BuildContext context, {
    required CartaThemePalette tema,
    required String nombreNegocio,
    required String logoUrl,
    required String eslogan,
    required String instagramUrl,
    required String mapsUrl,
    required String wifiRed,
    required String wifiPassword,
    required bool esPreview,
    required int totalPlatos,
  }) {
    final fraseEditorial = eslogan.trim().isNotEmpty
        ? eslogan.trim()
        : 'Especialidad · Cocina & Encuentro';

    final tieneIg = instagramUrl.trim().isNotEmpty;
    final tieneMaps = mapsUrl.trim().isNotEmpty;
    final tieneWifi = wifiRed.trim().isNotEmpty;
    final tieneBotonesSociales = tieneIg || tieneMaps || tieneWifi;

    return Container(
      decoration: BoxDecoration(
        color: tema.surface,
        border: Border(
          bottom: BorderSide(color: tema.border, width: tema.borderWidth),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Franja superior de estado y metadatos editoriales
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: tema.topStripBg,
              border: Border(
                bottom: BorderSide(color: tema.border, width: tema.borderWidth),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: tema.esShibuya
                        ? tema.accentHighlight
                        : tema.topStripText,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'CARTA DIGITAL · SALÓN ABIERTO',
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: tema.topStripText,
                  ),
                ),
                const Spacer(),
                if (esPreview)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: tema.esShibuya
                          ? tema.accentHighlight
                          : tema.accentPrimary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'MODO PREVIEW',
                      style: TextStyle(
                        fontFamily: kFontBody,
                        color: tema.esShibuya
                            ? tema.onAccentHighlight
                            : tema.onAccentPrimary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  )
                else
                  Text(
                    '$totalPlatos OPCIONES',
                    style: TextStyle(
                      fontFamily: kFontBody,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: tema.topStripText.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),

          // Bloque principal: Logo del negocio (en los 4 modelos) + Título Jugado Syne + Acciones
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Emblema / Logo del negocio (siempre visible en los 4 diseños)
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: tema.background,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: tema.esShibuya
                          ? tema.border
                          : tema.accentPrimary.withValues(alpha: 0.55),
                      width: tema.esShibuya ? 1.8 : 1.5,
                    ),
                    boxShadow: tema.esOscuro
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 60,
                      height: 60,
                      color: tema.surfaceAlt,
                      child: logoUrl.isNotEmpty
                          ? Image.network(
                              logoUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Icon(
                                Icons.local_cafe_outlined,
                                size: 28,
                                color: tema.accentPrimary,
                              ),
                            )
                          : Icon(
                              Icons.local_cafe_outlined,
                              size: 28,
                              color: tema.accentPrimary,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Título del negocio en tipografía jugada Syne ExtraBold + Frase + Botones
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombreNegocio.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: kFontDisplay,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: tema.textPrimary,
                          letterSpacing: 0.4,
                          height: 1.12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        fraseEditorial,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: kFontBody,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: tema.textSecondary,
                          height: 1.25,
                        ),
                      ),
                      if (tieneBotonesSociales) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            // Botón Instagram
                            if (tieneIg)
                              _buildHeaderQuickActionButton(
                                tema: tema,
                                tooltip: 'Ver Instagram del local',
                                activo: false,
                                bgOverride: tema.esShibuya
                                    ? tema.accentPrimary
                                    : null,
                                borderOverride:
                                    tema.esShibuya ? tema.border : null,
                                onTap: () => _abrirEnlaceExterno(
                                  instagramUrl,
                                  esInstagram: true,
                                ),
                                child: CustomPaint(
                                  size: const Size(16, 16),
                                  painter: _InstagramLogoPainter(
                                    color: tema.esShibuya
                                        ? Colors.white
                                        : tema.textPrimary,
                                  ),
                                ),
                              ),

                            // Botón Google Maps (al lado del logo de IG)
                            if (tieneMaps)
                              _buildHeaderQuickActionButton(
                                tema: tema,
                                tooltip: 'Cómo llegar en Google Maps',
                                activo: false,
                                bgOverride: tema.esShibuya
                                    ? tema.accentSecondary
                                    : null,
                                borderOverride:
                                    tema.esShibuya ? tema.border : null,
                                onTap: () => _abrirEnlaceExterno(mapsUrl),
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 17,
                                  color: tema.esShibuya
                                      ? Colors.white
                                      : tema.textPrimary,
                                ),
                              ),

                            // Botón Wi-Fi (opcional, solo aparece si se cargó wifiRed)
                            if (tieneWifi)
                              _buildHeaderQuickActionButton(
                                tema: tema,
                                tooltip: 'Ver red Wi-Fi y contraseña',
                                activo: _mostrarWifi,
                                bgOverride: tema.esShibuya
                                    ? tema.accentHighlight
                                    : null,
                                borderOverride:
                                    tema.esShibuya ? tema.border : null,
                                onTap: () {
                                  setState(() => _mostrarWifi = !_mostrarWifi);
                                },
                                child: Icon(
                                  Icons.wifi_rounded,
                                  size: 17,
                                  color: tema.esShibuya
                                      ? tema.onAccentHighlight
                                      : (_mostrarWifi
                                          ? tema.onAccentPrimary
                                          : tema.textPrimary),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Botón de Búsqueda [🔍]
                Semantics(
                  button: true,
                  label: 'Buscar plato o bebida',
                  child: Material(
                    color: _mostrarBuscador
                        ? tema.accentPrimary
                        : tema.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: _mostrarBuscador
                            ? tema.accentPrimary
                            : tema.border,
                        width: tema.borderWidth,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _toggleBuscador,
                      child: Padding(
                        padding: const EdgeInsets.all(11.0),
                        child: Icon(
                          _mostrarBuscador
                              ? Icons.close_rounded
                              : Icons.search_rounded,
                          size: 20,
                          color: _mostrarBuscador
                              ? tema.onAccentPrimary
                              : tema.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),

                if (!widget.embebidoEnPreview && Navigator.of(context).canPop())
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: IconButton(
                      tooltip: 'Volver al panel',
                      style: IconButton.styleFrom(
                        backgroundColor: tema.surfaceAlt,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: tema.border,
                            width: tema.borderWidth,
                          ),
                        ),
                      ),
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: tema.textPrimary,
                        size: 20,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
              ],
            ),
          ),

          // Panel desplegable de Wi-Fi (aparece al presionar el botón de Wi-Fi)
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: (_mostrarWifi && tieneWifi)
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: tema.wifiBannerBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: tema.wifiBannerBorder,
                    width: tema.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: tema.surface,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: tema.wifiBannerBorder,
                          width: tema.borderWidth,
                        ),
                      ),
                      child: Icon(
                        Icons.wifi_rounded,
                        size: 18,
                        color: tema.wifiBannerAccent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontFamily: kFontBody,
                                fontSize: 12.5,
                                color: tema.wifiBannerText,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Red Wi-Fi: ',
                                  style: TextStyle(
                                    color: tema.wifiBannerText
                                        .withValues(alpha: 0.75),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(
                                  text: wifiRed.trim(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 3),
                          RichText(
                            text: TextSpan(
                              style: TextStyle(
                                fontFamily: kFontBody,
                                fontSize: 12.5,
                                color: tema.wifiBannerText,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Contraseña: ',
                                  style: TextStyle(
                                    color: tema.wifiBannerText
                                        .withValues(alpha: 0.75),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(
                                  text: wifiPassword.trim().isNotEmpty
                                      ? wifiPassword.trim()
                                      : 'Abierta / Sin clave',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: tema.wifiBannerAccent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (wifiPassword.trim().isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          backgroundColor: tema.surface,
                          foregroundColor: tema.wifiBannerAccent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: tema.wifiBannerBorder,
                              width: tema.borderWidth,
                            ),
                          ),
                        ),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: wifiPassword.trim()),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Contraseña de Wi-Fi copiada al portapapeles',
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 13.5),
                        label: const Text(
                          'Copiar',
                          style: TextStyle(
                            fontFamily: kFontBody,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),

          // Buscador desplegable suave (solo visible cuando se toca la lupa)
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: _mostrarBuscador
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: SizedBox(
                height: 44,
                child: TextField(
                  controller: _searchCtrl,
                  focusNode: _searchFocus,
                  onChanged: (v) => setState(() => _busqueda = v),
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 14,
                    color: tema.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Buscar café, plato o ingrediente...',
                    hintStyle: TextStyle(
                      fontFamily: kFontBody,
                      color: tema.textMuted,
                      fontSize: 13.5,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      size: 19,
                      color: tema.accentPrimary,
                    ),
                    suffixIcon: _busqueda.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear_rounded,
                              size: 17,
                              color: tema.textSecondary,
                            ),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _busqueda = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: tema.background,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: tema.border,
                        width: tema.borderWidth,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: tema.accentPrimary,
                        width: 1.8,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ),
            ),
            secondChild: const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderQuickActionButton({
    required CartaThemePalette tema,
    required String tooltip,
    required bool activo,
    Color? bgOverride,
    Color? borderOverride,
    required VoidCallback onTap,
    required Widget child,
  }) {
    final bgColor =
        bgOverride ?? (activo ? tema.accentPrimary : tema.background);
    final borderColor =
        borderOverride ?? (activo ? tema.accentPrimary : tema.border);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tema.esShibuya ? 16 : 10),
          side: BorderSide(
            color: borderColor,
            width: tema.borderWidth,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(tema.esShibuya ? 16 : 10),
          onTap: onTap,
          child: SizedBox(
            width: 33,
            height: 33,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 2. CARRUSEL DE PÓSTERS "RECOMENDADOS DE HOY" (Opción A — Full-Bleed)
  // ===========================================================================
  Widget _buildHeroPosterCarousel(
    BuildContext context, {
    required CartaThemePalette tema,
    required List<Producto> recomendados,
    required Map<String, String> mapaNombresCat,
    required String whatsappNumero,
    required String nombreNegocio,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tema.accentHighlight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: tema.border,
                      width: tema.borderWidth,
                    ),
                  ),
                  child: Text(
                    '★ SELECCIÓN',
                    style: TextStyle(
                      fontFamily: kFontBody,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: tema.onAccentHighlight,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'RECOMENDADOS DE HOY',
                    style: TextStyle(
                      fontFamily: kFontDisplay,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: tema.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Text(
                  'Deslizá →',
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: tema.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 224,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: recomendados.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final prod = recomendados[i];
                final nombreCat =
                    mapaNombresCat[prod.categoriaId] ?? 'Especialidad';

                return GestureDetector(
                  onTap: () => _mostrarDetallePlato(
                    context,
                    prod,
                    nombreCat,
                    tema,
                    whatsappNumero: whatsappNumero,
                    nombreNegocio: nombreNegocio,
                  ),
                  child: Container(
                    width: 174,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: tema.border,
                        width: tema.borderWidth,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: tema.esOscuro ? 0.32 : 0.08,
                          ),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20.5),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Foto full-bleed de fondo
                          Image.network(
                            prod.fotoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: tema.surfaceAlt,
                              child: Icon(
                                Icons.local_cafe_outlined,
                                size: 40,
                                color: tema.textMuted,
                              ),
                            ),
                          ),

                          // Degradado editorial inferior para legibilidad perfecta
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                stops: [0.0, 0.42, 1.0],
                                colors: [
                                  Color(0x33000000),
                                  Color(0x11000000),
                                  Color(0xEB151412),
                                ],
                              ),
                            ),
                          ),

                          // Píldora superior de categoría
                          Positioned(
                            top: 10,
                            left: 10,
                            right: 10,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: tema.esShibuya
                                          ? tema.accentHighlight
                                          : tema.surface
                                              .withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.circular(20),
                                      border: tema.esShibuya
                                          ? Border.all(
                                              color: tema.border, width: 1.2)
                                          : null,
                                    ),
                                    child: Text(
                                      nombreCat,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: kFontBody,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: tema.esShibuya
                                            ? tema.onAccentHighlight
                                            : tema.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Información inferior sobre el póster
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 12,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  prod.nombre,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: kFontBody,
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    height: 1.18,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: tema.accentPrimary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    formatPrecio(prod.precioEnCentavos),
                                    style: TextStyle(
                                      fontFamily: kFontBody,
                                      color: tema.onAccentPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. DIVISOR EDITORIAL NUMERADO DE CATEGORÍA ("01 — CAFETERÍA")
  // ===========================================================================
  Widget _buildEditorialSectionHeader({
    required CartaThemePalette tema,
    required String numero,
    required String titulo,
    required int cantidad,
  }) {
    // En Shibuya Bauhaus el encabezado de sección es una barra azul cobalto tipo bloque
    if (tema.esShibuya) {
      return Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: tema.accentSecondary,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: tema.border, width: tema.borderWidth),
          ),
          child: Row(
            children: [
              Text(
                '[$numero] — ${titulo.toUpperCase()}',
                style: TextStyle(
                  fontFamily: kFontDisplay,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: tema.onAccentSecondary,
                  letterSpacing: 0.2,
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: tema.accentHighlight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$cantidad',
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: tema.onAccentHighlight,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tema.esOscuro) ...[
            Container(
              height: 1.5,
              width: 72,
              color: tema.accentPrimary,
            ),
            const SizedBox(height: 8),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tema.accentPrimary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  numero,
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: tema.onAccentPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  titulo.toUpperCase(),
                  style: TextStyle(
                    fontFamily: kFontDisplay,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: tema.esOscuro ? tema.accentPrimary : tema.textPrimary,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              Text(
                '$cantidad ${cantidad == 1 ? "opción" : "opciones"}',
                style: TextStyle(
                  fontFamily: kFontBody,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: tema.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            height: 1.1,
            color: tema.border,
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. TARJETA HERO PANORÁMICA (Opción B — El 1er plato con foto de cada sección)
  // ===========================================================================
  Widget _buildPanoramicHeroCard(
    BuildContext context, {
    required CartaThemePalette tema,
    required Producto prod,
    required String nombreCategoria,
    required String whatsappNumero,
    required String nombreNegocio,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: tema.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _mostrarDetallePlato(
            context,
            prod,
            nombreCategoria,
            tema,
            whatsappNumero: whatsappNumero,
            nombreNegocio: nombreNegocio,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: tema.border, width: tema.borderWidth),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Imagen panorámica superior con badge y precio flotante
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20.5),
                      ),
                      child: Container(
                        height: 176,
                        width: double.infinity,
                        color: tema.surfaceAlt,
                        child: Image.network(
                          prod.fotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Icon(
                              Icons.local_cafe_outlined,
                              size: 40,
                              color: tema.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4.5),
                        decoration: BoxDecoration(
                          color: tema.esShibuya
                              ? tema.accentHighlight
                              : tema.surface.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: tema.border,
                            width: tema.borderWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 12,
                              color: tema.esShibuya
                                  ? tema.onAccentHighlight
                                  : tema.accentPrimary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'DESTACADO DE SECCIÓN',
                              style: TextStyle(
                                fontFamily: kFontBody,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: tema.esShibuya
                                    ? tema.onAccentHighlight
                                    : tema.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: tema.accentPrimary,
                          borderRadius: BorderRadius.circular(10),
                          border: tema.esShibuya
                              ? Border.all(
                                  color: tema.border, width: tema.borderWidth)
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          formatPrecio(prod.precioEnCentavos),
                          style: TextStyle(
                            fontFamily: kFontBody,
                            color: tema.onAccentPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Pie editorial de la tarjeta Hero
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prod.nombre,
                        style: TextStyle(
                          fontFamily: kFontBody,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                          color: tema.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (prod.descripcion.trim().isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          prod.descripcion,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: kFontBody,
                            fontSize: 13.5,
                            color: tema.textSecondary,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===========================================================================
  // 5. GRILLA BENTO CUADRADA 2x2 PARA PLATOS CON FOTO (Opción B)
  // ===========================================================================
  Widget _buildBentoSquareGrid2x2(
    BuildContext context, {
    required CartaThemePalette tema,
    required List<Producto> platos,
    required String nombreCategoria,
    required String whatsappNumero,
    required String nombreNegocio,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final usarDosColumnas = constraints.maxWidth >= 300;
          final anchoTarjeta = usarDosColumnas
              ? (constraints.maxWidth - 12) / 2
              : constraints.maxWidth;

          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: platos.map((prod) {
              return SizedBox(
                width: anchoTarjeta,
                child: Material(
                  color: tema.surface,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _mostrarDetallePlato(
                      context,
                      prod,
                      nombreCategoria,
                      tema,
                      whatsappNumero: whatsappNumero,
                      nombreNegocio: nombreNegocio,
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: tema.border,
                          width: tema.borderWidth,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Foto cuadrada/rectangular con pastilla de precio flotante
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(16.5),
                                ),
                                child: Container(
                                  height: 124,
                                  width: double.infinity,
                                  color: tema.surfaceAlt,
                                  child: Image.network(
                                    prod.fotoUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Center(
                                      child: Icon(
                                        Icons.local_cafe_outlined,
                                        size: 30,
                                        color: tema.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: tema.accentPrimary,
                                    borderRadius: BorderRadius.circular(8),
                                    border: tema.esShibuya
                                        ? Border.all(
                                            color: tema.border, width: 1.2)
                                        : null,
                                  ),
                                  child: Text(
                                    formatPrecio(prod.precioEnCentavos),
                                    style: TextStyle(
                                      fontFamily: kFontBody,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: tema.onAccentPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Texto compacto de la celda Bento
                          Padding(
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prod.nombre,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: kFontBody,
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: tema.textPrimary,
                                    height: 1.2,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                if (prod.descripcion.trim().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    prod.descripcion,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: kFontBody,
                                      fontSize: 11.5,
                                      color: tema.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // 6. TICKET DE CATA / BARRA DE ESPECIALIDAD PARA ÍTEMS SIN FOTO (Opción B)
  // ===========================================================================
  Widget _buildSpecialtyTastingTicket(
    BuildContext context, {
    required CartaThemePalette tema,
    required List<Producto> itemsSinFoto,
    required String nombreCategoria,
    required bool tieneFotosArriba,
    required String whatsappNumero,
    required String nombreNegocio,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 2, bottom: 8),
      decoration: BoxDecoration(
        color: tema.ticketBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tema.border, width: tema.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabecera técnica tipo ficha de cafetería de especialidad
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: tema.ticketHeaderBg,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16.5)),
              border: Border(
                bottom: BorderSide(color: tema.border, width: tema.borderWidth),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.receipt_long_outlined,
                  size: 15,
                  color: tema.ticketHeaderText,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    tieneFotosArriba
                        ? 'BARRA CLÁSICA & EXTRAS · $nombreCategoria'
                            .toUpperCase()
                        : 'CARTA DE BARRA · $nombreCategoria'.toUpperCase(),
                    style: TextStyle(
                      fontFamily: kFontDisplay,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: tema.ticketHeaderText,
                    ),
                  ),
                ),
                Text(
                  'PRECIO',
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: tema.ticketHeaderText.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),

          // Filas arquitectónicas del Ticket
          ...List.generate(itemsSinFoto.length, (i) {
            final prod = itemsSinFoto[i];
            final esUltimo = i == itemsSinFoto.length - 1;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: esUltimo
                    ? const BorderRadius.vertical(bottom: Radius.circular(16.5))
                    : BorderRadius.zero,
                onTap: () => _mostrarDetallePlato(
                  context,
                  prod,
                  nombreCategoria,
                  tema,
                  whatsappNumero: whatsappNumero,
                  nombreNegocio: nombreNegocio,
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: esUltimo
                        ? null
                        : Border(
                            bottom: BorderSide(
                              color: tema.border.withValues(alpha: 0.75),
                              width: 0.8,
                            ),
                          ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i.isEven
                              ? tema.accentPrimary
                              : tema.accentSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              prod.nombre,
                              style: TextStyle(
                                fontFamily: kFontBody,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: tema.textPrimary,
                              ),
                            ),
                            if (prod.descripcion.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                prod.descripcion,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: kFontBody,
                                  fontSize: 12,
                                  color: tema.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4.5),
                        decoration: BoxDecoration(
                          color: tema.surfaceAlt,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: tema.border.withValues(alpha: 0.65),
                          ),
                        ),
                        child: Text(
                          formatPrecio(prod.precioEnCentavos),
                          style: TextStyle(
                            fontFamily: kFontBody,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: tema.esOscuro
                                ? tema.accentPrimary
                                : tema.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEmptyMenuState(String query, CartaThemePalette tema) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: tema.surfaceAlt,
                shape: BoxShape.circle,
              ),
              child: Icon(
                query.isNotEmpty
                    ? Icons.search_off_rounded
                    : Icons.menu_book_outlined,
                size: 44,
                color: tema.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              query.isNotEmpty
                  ? 'Sin resultados para "$_busqueda"'
                  : 'Carta en preparación',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: kFontDisplay,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: tema.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              query.isNotEmpty
                  ? 'Probá buscando con otra palabra o limpiá el filtro.'
                  : 'El local está actualizando sus platos y especialidades.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: kFontBody,
                fontSize: 13.5,
                color: tema.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- FOOTER OBLIGATORIO DE DISTRIBUCIÓN (AGENTS.md §1) ---
  Widget _buildViralFooter(BuildContext context, CartaThemePalette tema) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tema.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tema.border, width: tema.borderWidth),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: tema.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.qr_code_2_rounded,
              color: tema.accentPrimary,
              size: 26,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '¿Tenés una cafetería o restaurante?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: kFontDisplay,
              fontWeight: FontWeight.w800,
              fontSize: 15.5,
              color: tema.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Creá tu carta digital con código QR en minutos. Diseño de autor, rápido y sin instalaciones.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: kFontBody,
              fontSize: 12.5,
              color: tema.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: tema.accentPrimary,
                foregroundColor: tema.onAccentPrimary,
              ),
              onPressed: () {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/', (_) => false);
              },
              icon: const Icon(Icons.auto_awesome_outlined, size: 16),
              label: const Text(
                'Creado con MenuQR · Creá tu menú gratis',
                style: TextStyle(
                  fontFamily: kFontBody,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Pantalla de menú pausado/suspendido ---
  Widget _buildMenuPausadoScreen({
    required String titulo,
    required String mensaje,
    required CartaThemePalette tema,
  }) {
    return Scaffold(
      backgroundColor: tema.background,
      appBar: AppBar(
        backgroundColor: tema.surface,
        foregroundColor: tema.textPrimary,
        title: const Text('Carta Digital'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: tema.surfaceAlt,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.storefront_outlined,
                  size: 56,
                  color: tema.accentPrimary,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: kFontDisplay,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: tema.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Text(
                  mensaje,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: kFontBody,
                    fontSize: 15,
                    color: tema.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// DELEGATE STICKY PARA LA BARRA DE CATEGORÍAS NUMERADAS CON BLUR
// =============================================================================
class _StickyCategoryBarDelegate extends SliverPersistentHeaderDelegate {
  final CartaThemePalette tema;
  final List<Categoria> categorias;
  final String? filtroActualId;
  final Map<String, List<Producto>> productosPorCategoria;
  final ValueChanged<String?> onSelectCategoria;

  _StickyCategoryBarDelegate({
    required this.tema,
    required this.categorias,
    required this.filtroActualId,
    required this.productosPorCategoria,
    required this.onSelectCategoria,
  });

  @override
  double get minExtent => 54;

  @override
  double get maxExtent => 54;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            color: tema.background.withValues(alpha: 0.88),
            border: Border(
              bottom: BorderSide(color: tema.border, width: tema.borderWidth),
            ),
          ),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _buildStickyPill(
                texto: '★ Todos',
                seleccionado: filtroActualId == null,
                onTap: () => onSelectCategoria(null),
              ),
              ...List.generate(categorias.length, (i) {
                final cat = categorias[i];
                final numStr = (i + 1).toString().padLeft(2, '0');
                final cant = productosPorCategoria[cat.id]?.length ?? 0;
                final sel = filtroActualId == cat.id;

                return _buildStickyPill(
                  texto: '$numStr · ${cat.nombre} ($cant)',
                  seleccionado: sel,
                  onTap: () => onSelectCategoria(sel ? null : cat.id),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStickyPill({
    required String texto,
    required bool seleccionado,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: seleccionado ? tema.accentPrimary : tema.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: seleccionado ? tema.accentPrimary : tema.border,
                width: tema.borderWidth,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              texto,
              style: TextStyle(
                fontFamily: kFontBody,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: seleccionado ? tema.onAccentPrimary : tema.textPrimary,
                letterSpacing: -0.1,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyCategoryBarDelegate oldDelegate) {
    return oldDelegate.tema.id != tema.id ||
        oldDelegate.filtroActualId != filtroActualId ||
        oldDelegate.categorias != categorias ||
        oldDelegate.productosPorCategoria != productosPorCategoria;
  }
}

/// Dibuja el isotipo vectorial oficial de Instagram (cámara minimalista).
class _InstagramLogoPainter extends CustomPainter {
  final Color color;

  const _InstagramLogoPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Contorno redondeado (squircle)
    final rect = Rect.fromLTWH(
      size.width * 0.08,
      size.height * 0.08,
      size.width * 0.84,
      size.height * 0.84,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.25)),
      strokePaint,
    );

    // Lente circular central
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.5),
      size.width * 0.20,
      strokePaint,
    );

    // Punto superior derecho (flash)
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.28),
      size.width * 0.06,
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _InstagramLogoPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Dibuja el isotipo vectorial oficial de WhatsApp (globo de diálogo + auricular).
class _WhatsAppLogoPainter extends CustomPainter {
  final Color color;

  const _WhatsAppLogoPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Globo de diálogo exterior con cola inferior izquierda
    final bubblePath = Path();
    final center = Offset(w * 0.51, h * 0.48);
    final radius = w * 0.40;

    // Arco circular casi completo dejando abertura abajo a la izquierda para la cola
    bubblePath.addArc(
      Rect.fromCircle(center: center, radius: radius),
      2.48, // ~142 grados (abajo-izquierda)
      5.52, // ~316 grados de recorrido
    );

    // Cola puntiaguda característica abajo a la izquierda
    bubblePath.lineTo(w * 0.11, h * 0.89);
    bubblePath.lineTo(w * 0.30, h * 0.81);
    bubblePath.close();

    canvas.drawPath(bubblePath, strokePaint);

    // Auricular telefónico interno inclinado
    final phonePath = Path()
      ..moveTo(w * 0.38, h * 0.32)
      ..quadraticBezierTo(w * 0.33, h * 0.33, w * 0.33, h * 0.40)
      ..quadraticBezierTo(w * 0.34, h * 0.54, w * 0.47, h * 0.62)
      ..quadraticBezierTo(w * 0.60, h * 0.69, w * 0.68, h * 0.64)
      ..quadraticBezierTo(w * 0.72, h * 0.60, w * 0.69, h * 0.56)
      ..lineTo(w * 0.62, h * 0.52)
      ..quadraticBezierTo(w * 0.59, h * 0.51, w * 0.57, h * 0.54)
      ..lineTo(w * 0.54, h * 0.57)
      ..quadraticBezierTo(w * 0.46, h * 0.53, w * 0.42, h * 0.45)
      ..lineTo(w * 0.45, h * 0.42)
      ..quadraticBezierTo(w * 0.47, h * 0.40, w * 0.45, h * 0.37)
      ..close();

    canvas.drawPath(phonePath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _WhatsAppLogoPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
