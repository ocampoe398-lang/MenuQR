import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../models/producto.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../providers/productos_provider.dart';
import '../../utils/japandi_theme.dart';

class EditarProductoScreen extends ConsumerStatefulWidget {
  final Producto? producto;
  final String? categoriaIdInicial;

  const EditarProductoScreen({
    super.key,
    this.producto,
    this.categoriaIdInicial,
  });

  @override
  ConsumerState<EditarProductoScreen> createState() =>
      _EditarProductoScreenState();
}

class _EditarProductoScreenState extends ConsumerState<EditarProductoScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;
  late final TextEditingController _precioController;

  String? _categoriaSeleccionadaId;
  Uint8List? _nuevaFotoBytes;
  String _fotoUrlActual = '';
  bool _guardando = false;

  bool get esEdicion => widget.producto != null;

  @override
  void initState() {
    super.initState();
    final prod = widget.producto;
    _nombreController = TextEditingController(text: prod?.nombre ?? '');
    _descripcionController =
        TextEditingController(text: prod?.descripcion ?? '');
    _precioController = TextEditingController(
      text: prod != null ? (prod.precioEnCentavos / 100).toStringAsFixed(2) : '',
    );
    _categoriaSeleccionadaId = prod?.categoriaId ?? widget.categoriaIdInicial;
    _fotoUrlActual = prod?.fotoUrl ?? '';
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFoto() async {
    try {
      final picker = ImagePicker();
      final XFile? imagen = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (imagen != null) {
        final bytes = await imagen.readAsBytes();
        setState(() {
          _nuevaFotoBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al seleccionar imagen: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoriaSeleccionadaId == null || _categoriaSeleccionadaId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor seleccioná una categoría')),
      );
      return;
    }

    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    final precioDouble =
        double.tryParse(_precioController.text.trim().replaceAll(',', '.')) ??
            0;
    final int precioEnCentavos = (precioDouble * 100).round();

    setState(() => _guardando = true);
    try {
      final firestoreService = ref.read(firestoreServiceProvider);
      final storageService = ref.read(storageServiceProvider);

      String productoId = widget.producto?.id ?? '';
      String fotoFinalUrl = _fotoUrlActual;

      if (esEdicion) {
        if (_nuevaFotoBytes != null) {
          fotoFinalUrl = await storageService.subirFotoProducto(
            uid: uid,
            productoId: productoId,
            bytes: _nuevaFotoBytes!,
          );
        }

        await firestoreService.actualizarProducto(
          uid: uid,
          productoId: productoId,
          nombre: _nombreController.text.trim(),
          descripcion: _descripcionController.text.trim(),
          precioEnCentavos: precioEnCentavos,
          categoriaId: _categoriaSeleccionadaId!,
          fotoUrl: fotoFinalUrl,
        );
      } else {
        productoId = await firestoreService.crearProducto(
          uid: uid,
          nombre: _nombreController.text.trim(),
          descripcion: _descripcionController.text.trim(),
          precioEnCentavos: precioEnCentavos,
          categoriaId: _categoriaSeleccionadaId!,
          fotoUrl: '',
        );

        if (_nuevaFotoBytes != null) {
          fotoFinalUrl = await storageService.subirFotoProducto(
            uid: uid,
            productoId: productoId,
            bytes: _nuevaFotoBytes!,
          );
          await firestoreService.actualizarProducto(
            uid: uid,
            productoId: productoId,
            fotoUrl: fotoFinalUrl,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              esEdicion ? 'Producto actualizado' : 'Producto creado con éxito',
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar producto: $e'),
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
    final categoriasAsync = ref.watch(categoriasProvider);

    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      appBar: AppBar(
        title: Text(esEdicion ? 'Editar producto' : 'Nuevo producto'),
      ),
      body: Stack(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: JapandiColors.ceramicWhite,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: JapandiColors.stoneBorder),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Zona de Fotografía Japandi
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: JapandiColors.hinokiPaper,
                            borderRadius: BorderRadius.circular(18),
                            border:
                                Border.all(color: JapandiColors.stoneBorder),
                          ),
                          child: Column(
                            children: [
                              if (_nuevaFotoBytes != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.memory(
                                    _nuevaFotoBytes!,
                                    height: 160,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else if (_fotoUrlActual.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.network(
                                    _fotoUrlActual,
                                    height: 160,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      height: 140,
                                      color: JapandiColors.oatStone,
                                      child: const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          color: JapandiColors.mutedStone,
                                          size: 38,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    color: JapandiColors.matchaSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 30,
                                    color: JapandiColors.deepMoss,
                                  ),
                                ),
                              const SizedBox(height: 12),
                              Text(
                                (_nuevaFotoBytes != null ||
                                        _fotoUrlActual.isNotEmpty)
                                    ? 'Se mostrará como Tarjeta con Foto en la carta'
                                    : 'Opcional · Sin foto se verá como Celda Bento Pastel',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: JapandiColors.bambooGray,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed:
                                    _guardando ? null : _seleccionarFoto,
                                icon: const Icon(Icons.upload_outlined,
                                    size: 18),
                                label: Text(
                                  (_nuevaFotoBytes != null ||
                                          _fotoUrlActual.isNotEmpty)
                                      ? 'Cambiar fotografía'
                                      : 'Subir foto del plato (Opcional)',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),

                        // Nombre
                        const Text(
                          'Nombre del plato o bebida',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: JapandiColors.sumiInk,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nombreController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            hintText:
                                'Ej: Flat White de Especialidad, Milanesa Napolitana',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Ingresá el nombre del producto'
                              : null,
                        ),
                        const SizedBox(height: 18),

                        // Fila de Precio y Categoría
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Precio
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Precio',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: JapandiColors.sumiInk,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextFormField(
                                    controller: _precioController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    // AGENTS.md §12: Rechazar letras en el campo de precio
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.,]'),
                                      ),
                                    ],
                                    decoration: const InputDecoration(
                                      prefixText: '\$ ',
                                      hintText: '0.00',
                                    ),
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'Ingresá el precio';
                                      }
                                      final parsed = double.tryParse(
                                          v.replaceAll(',', '.'));
                                      if (parsed == null || parsed < 0) {
                                        return 'Precio no válido';
                                      }
                                      return null;
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),

                            // Categoría
                            Expanded(
                              flex: 1,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Categoría',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: JapandiColors.sumiInk,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  categoriasAsync.when(
                                    loading: () => const Center(
                                        child: LinearProgressIndicator()),
                                    error: (_, __) => const Text(
                                        'Error al cargar categorías'),
                                    data: (categorias) {
                                      if (_categoriaSeleccionadaId == null &&
                                          categorias.isNotEmpty) {
                                        _categoriaSeleccionadaId =
                                            categorias.first.id;
                                      }

                                      return DropdownButtonFormField<String>(
                                        isExpanded: true,
                                        value: categorias.any((c) =>
                                                c.id ==
                                                _categoriaSeleccionadaId)
                                            ? _categoriaSeleccionadaId
                                            : null,
                                        items: categorias.map((cat) {
                                          return DropdownMenuItem<String>(
                                            value: cat.id,
                                            child: Text(
                                              cat.nombre,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          );
                                        }).toList(),
                                        onChanged: (val) {
                                          setState(() {
                                            _categoriaSeleccionadaId = val;
                                          });
                                        },
                                        validator: (v) =>
                                            v == null ? 'Elegí categoría' : null,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // Descripción
                        const Text(
                          'Descripción (Opcional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: JapandiColors.sumiInk,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _descripcionController,
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            hintText:
                                'Ingredientes, notas de cata, guarnición o tamaño...',
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Botón GUARDAR
                        SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: _guardando ? null : _guardar,
                            child: Text(
                              esEdicion
                                  ? 'Guardar cambios'
                                  : 'Crear producto en la carta',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_guardando)
            Container(
              color: JapandiColors.sumiInk.withValues(alpha: 0.4),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                  decoration: BoxDecoration(
                    color: JapandiColors.ceramicWhite,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: JapandiColors.deepMoss),
                      SizedBox(height: 16),
                      Text(
                        'Guardando producto y sincronizando...',
                        style: TextStyle(
                          color: JapandiColors.sumiInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
