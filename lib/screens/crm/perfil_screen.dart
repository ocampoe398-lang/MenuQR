import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../services/storage_service.dart';
import '../../utils/japandi_theme.dart';

class PerfilScreen extends ConsumerStatefulWidget {
  final Usuario perfil;

  const PerfilScreen({super.key, required this.perfil});

  @override
  ConsumerState<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends ConsumerState<PerfilScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _negocioCtrl;
  late final TextEditingController _whatsappCtrl;
  late final TextEditingController _esloganCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _mapsCtrl;
  late final TextEditingController _wifiRedCtrl;
  late final TextEditingController _wifiPassCtrl;

  bool _guardando = false;
  bool _subiendoLogo = false;
  String? _logoUrlPreview;
  late String _temaCartaSeleccionado;

  @override
  void initState() {
    super.initState();
    _nombreCtrl = TextEditingController(text: widget.perfil.nombre);
    _negocioCtrl = TextEditingController(text: widget.perfil.nombreNegocio);
    _whatsappCtrl = TextEditingController(text: widget.perfil.whatsappNumero);
    _esloganCtrl = TextEditingController(text: widget.perfil.eslogan);
    _instagramCtrl = TextEditingController(text: widget.perfil.instagramUrl);
    _mapsCtrl = TextEditingController(text: widget.perfil.mapsUrl);
    _wifiRedCtrl = TextEditingController(text: widget.perfil.wifiRed);
    _wifiPassCtrl = TextEditingController(text: widget.perfil.wifiPassword);
    _temaCartaSeleccionado = widget.perfil.temaCarta.isNotEmpty
        ? widget.perfil.temaCarta
        : 'estandar';
    _logoUrlPreview =
        widget.perfil.logoUrl.isNotEmpty ? widget.perfil.logoUrl : null;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _negocioCtrl.dispose();
    _whatsappCtrl.dispose();
    _esloganCtrl.dispose();
    _instagramCtrl.dispose();
    _mapsCtrl.dispose();
    _wifiRedCtrl.dispose();
    _wifiPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _seleccionarLogo() async {
    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    try {
      final picker = ImagePicker();
      final imagen = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 75,
      );
      if (imagen == null) return;

      setState(() => _subiendoLogo = true);

      final bytes = await imagen.readAsBytes();
      final storageService = StorageService();
      final url = await storageService.subirLogo(uid: uid, bytes: bytes);

      await ref.read(firestoreServiceProvider).actualizarPerfil(
            uid: uid,
            logoUrl: url,
          );

      if (mounted) {
        setState(() => _logoUrlPreview = url);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logo actualizado correctamente')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              kIsWeb
                  ? 'Error al subir logo. Asegurate de tener Firebase Storage habilitado.'
                  : 'Error al subir logo: $e',
            ),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _subiendoLogo = false);
    }
  }

  Future<void> _guardarPerfil() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    setState(() => _guardando = true);
    try {
      await ref.read(firestoreServiceProvider).actualizarPerfil(
            uid: uid,
            nombre: _nombreCtrl.text,
            nombreNegocio: _negocioCtrl.text,
            whatsappNumero: _whatsappCtrl.text,
            eslogan: _esloganCtrl.text,
            instagramUrl: _instagramCtrl.text,
            mapsUrl: _mapsCtrl.text,
            wifiRed: _wifiRedCtrl.text,
            wifiPassword: _wifiPassCtrl.text,
            temaCarta: _temaCartaSeleccionado,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil guardado correctamente')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      appBar: AppBar(
        title: const Text('Perfil del Negocio'),
        actions: [
          if (_guardando)
            const Padding(
              padding: EdgeInsets.only(right: 16.0),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: JapandiColors.deepMoss,
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton(
                onPressed: _guardarPerfil,
                child: const Text(
                  'Guardar',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: JapandiColors.ceramicWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: JapandiColors.stoneBorder),
                ),
                child: Column(
                  children: [
                    // --- Avatar / Logo ---
                    Center(
                      child: Stack(
                        children: [
                          GestureDetector(
                            onTap: _subiendoLogo ? null : _seleccionarLogo,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                    color: JapandiColors.matchaMist, width: 2),
                              ),
                              child: CircleAvatar(
                                radius: 56,
                                backgroundColor: JapandiColors.matchaSoft,
                                backgroundImage: _logoUrlPreview != null
                                    ? NetworkImage(_logoUrlPreview!)
                                    : null,
                                child: _logoUrlPreview == null
                                    ? const Icon(
                                        Icons.local_cafe_outlined,
                                        size: 44,
                                        color: JapandiColors.deepMoss,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: _subiendoLogo ? null : _seleccionarLogo,
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(
                                  color: JapandiColors.deepMoss,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: JapandiColors.ceramicWhite,
                                      width: 2),
                                ),
                                child: _subiendoLogo
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Tocá el emblema para subir o cambiar tu logo',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: JapandiColors.bambooGray,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // --- Formulario ---
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tu nombre (Administrador)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nombreCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Ej: Sofía Martínez',
                              prefixIcon:
                                  Icon(Icons.person_outline_rounded, size: 20),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Ingresá tu nombre';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Nombre de la cafetería o restaurante',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _negocioCtrl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              hintText: 'Ej: Edén Café & Bistró',
                              prefixIcon:
                                  Icon(Icons.storefront_outlined, size: 20),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'Ingresá el nombre de tu negocio';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // --- Número de WhatsApp (OBLIGATORIO) ---
                          Row(
                            children: [
                              const Text(
                                'Número de contacto por WhatsApp',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: JapandiColors.sumiInk,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: JapandiColors.matchaSoft,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: JapandiColors.matchaMist,
                                  ),
                                ),
                                child: const Text(
                                  'Obligatorio',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: JapandiColors.deepMoss,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _whatsappCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              hintText: 'Ej: +54 9 11 2345-6789',
                              helperText:
                                  'Se vinculará al botón flotante de WhatsApp y al botón "Solicitar" de cada producto.',
                              helperMaxLines: 2,
                              prefixIcon:
                                  Icon(Icons.chat_bubble_outline_rounded, size: 20),
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) {
                                return 'El número de WhatsApp es obligatorio para tu carta';
                              }
                              final soloDigitos =
                                  v.replaceAll(RegExp(r'[^0-9]'), '');
                              if (soloDigitos.length < 8) {
                                return 'Ingresá un número de WhatsApp válido (con código de área)';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // --- Frase / Eslogan de la Carta ---
                          const Text(
                            'Frase o especialidad debajo del nombre (Carta Pública)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _esloganCtrl,
                            maxLength: 55,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              hintText: 'Especialidad · Cocina & Encuentro',
                              helperText:
                                  'Aparece debajo del nombre de tu local (máx. 55 caracteres para cuidar el diseño).',
                              helperMaxLines: 2,
                              prefixIcon:
                                  Icon(Icons.auto_awesome_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // --- Selector de Diseño / Tema de Carta Pública ---
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: JapandiColors.oatStone,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.style_outlined,
                                    size: 18, color: JapandiColors.deepMoss),
                                SizedBox(width: 8),
                                Text(
                                  'Diseño y Estilo de tu Carta Pública',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: JapandiColors.sumiInk,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Elegí la estética que verán tus clientes al escanear el código QR:',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: JapandiColors.bambooGray,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Column(
                            children: CartaThemePalette.todos.map((tema) {
                              final seleccionado =
                                  _temaCartaSeleccionado == tema.id;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    setState(() =>
                                        _temaCartaSeleccionado = tema.id);
                                  },
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: seleccionado
                                          ? JapandiColors.matchaSoft
                                              .withValues(alpha: 0.55)
                                          : JapandiColors.ceramicWhite,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: seleccionado
                                            ? JapandiColors.deepMoss
                                            : JapandiColors.stoneBorder,
                                        width: seleccionado ? 1.8 : 1.0,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        // Mini muestra cromática del tema
                                        Container(
                                          width: 52,
                                          height: 52,
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: tema.background,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: tema.border,
                                              width: tema.borderWidth,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Container(
                                                    width: 16,
                                                    height: 16,
                                                    decoration: BoxDecoration(
                                                      color: tema.accentPrimary,
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  Container(
                                                    width: 16,
                                                    height: 16,
                                                    decoration: BoxDecoration(
                                                      color: tema.esShibuya
                                                          ? tema.accentSecondary
                                                          : tema.surface,
                                                      shape: BoxShape.circle,
                                                      border: Border.all(
                                                        color: tema.border,
                                                        width: 1,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Container(
                                                height: 12,
                                                width: double.infinity,
                                                decoration: BoxDecoration(
                                                  color: tema.esShibuya
                                                      ? tema.accentHighlight
                                                      : tema.surfaceAlt,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    tema.nombre,
                                                    style: const TextStyle(
                                                      fontFamily: kFontDisplay,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          JapandiColors.sumiInk,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          JapandiColors.oatStone,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                    child: Text(
                                                      tema.subtitulo,
                                                      style: const TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: JapandiColors
                                                            .bambooGray,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                tema.descripcionCorta,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  color:
                                                      JapandiColors.bambooGray,
                                                  height: 1.3,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          seleccionado
                                              ? Icons.check_circle_rounded
                                              : Icons.radio_button_unchecked,
                                          color: seleccionado
                                              ? JapandiColors.deepMoss
                                              : JapandiColors.mutedStone,
                                          size: 22,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 24),

                          // --- Divisor Redes y Ubicación ---
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: JapandiColors.oatStone,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.share_location_rounded,
                                    size: 18, color: JapandiColors.deepMoss),
                                SizedBox(width: 8),
                                Text(
                                  'Redes y Ubicación en la Carta (Opcional)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: JapandiColors.sumiInk,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'Instagram del negocio (URL o @usuario)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _instagramCtrl,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              hintText:
                                  'https://instagram.com/tucafeteria o @tucafeteria',
                              prefixIcon:
                                  Icon(Icons.camera_alt_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'Ubicación en Google Maps (URL)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _mapsCtrl,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              hintText: 'https://maps.app.goo.gl/...',
                              prefixIcon:
                                  Icon(Icons.location_on_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // --- Divisor Wi-Fi para Clientes ---
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: JapandiColors.oatStone,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.wifi_rounded,
                                    size: 18, color: JapandiColors.deepMoss),
                                SizedBox(width: 8),
                                Text(
                                  'Wi-Fi para Clientes en Mesa (Opcional)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: JapandiColors.sumiInk,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'Nombre de la Red Wi-Fi (SSID)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _wifiRedCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Ej: EdenCafe_Clientes (dejar vacío para ocultar)',
                              prefixIcon: Icon(Icons.wifi_rounded, size: 20),
                            ),
                          ),
                          const SizedBox(height: 16),

                          const Text(
                            'Contraseña del Wi-Fi',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: JapandiColors.sumiInk,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _wifiPassCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Ej: cafe2026',
                              prefixIcon: Icon(Icons.key_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Nota informativa en Matcha Soft
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: JapandiColors.matchaSoft,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: JapandiColors.matchaMist),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.info_outline_rounded,
                                    size: 18, color: JapandiColors.deepMoss),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Los botones de Instagram, Maps y Wi-Fi aparecen automáticamente en la cabecera de tu carta pública solo cuando completás sus campos.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: JapandiColors.sumiInk,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),

                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: FilledButton(
                              onPressed: _guardando ? null : _guardarPerfil,
                              child: _guardando
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Guardar cambios',
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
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
  }
}
