import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/producto.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../providers/productos_provider.dart';
import '../../utils/formato.dart';
import '../../utils/japandi_theme.dart';
import 'editar_producto_screen.dart';

class ProductosScreen extends ConsumerStatefulWidget {
  const ProductosScreen({super.key});

  @override
  ConsumerState<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends ConsumerState<ProductosScreen> {
  String? _filtroCategoriaId;
  bool _procesando = false;

  /// Edición Rápida de Precio en 1 Clic (UX Gastronómica Japandi).
  /// Guarda siempre como entero en centavos (AGENTS.md §3 y §9).
  Future<void> _editarPrecioRapido(Producto prod) async {
    final precioInicial = (prod.precioEnCentavos / 100).toStringAsFixed(2);
    final ctrl = TextEditingController(text: precioInicial);
    final formKey = GlobalKey<FormState>();

    final nuevoPrecioCentavos = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cambio rápido de precio'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prod.nombre,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: JapandiColors.bambooGray,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: ctrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Nuevo precio',
                  prefixText: '\$ ',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Ingresá un precio';
                  final parsed =
                      double.tryParse(v.trim().replaceAll(',', '.'));
                  if (parsed == null || parsed < 0) return 'Precio no válido';
                  return null;
                },
                onFieldSubmitted: (_) {
                  if (formKey.currentState!.validate()) {
                    final parsed =
                        double.parse(ctrl.text.trim().replaceAll(',', '.'));
                    Navigator.of(ctx).pop((parsed * 100).round());
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                final parsed =
                    double.parse(ctrl.text.trim().replaceAll(',', '.'));
                Navigator.of(ctx).pop((parsed * 100).round());
              }
            },
            child: const Text('Actualizar precio'),
          ),
        ],
      ),
    );

    if (nuevoPrecioCentavos == null ||
        nuevoPrecioCentavos == prod.precioEnCentavos) {
      return;
    }

    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    setState(() => _procesando = true);
    try {
      await ref.read(firestoreServiceProvider).actualizarProducto(
            uid: uid,
            productoId: prod.id,
            precioEnCentavos: nuevoPrecioCentavos,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Precio de "${prod.nombre}" actualizado a ${formatPrecio(nuevoPrecioCentavos)}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar precio: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _eliminarProducto(Producto producto) async {
    // AGENTS.md §9: Diálogo estándar obligatorio
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: JapandiColors.terracottaError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    setState(() => _procesando = true);
    try {
      await ref.read(firestoreServiceProvider).eliminarProducto(
            uid: uid,
            productoId: producto.id,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Producto "${producto.nombre}" eliminado')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al borrar: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _toggleDisponible(Producto producto, bool valor) async {
    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    try {
      await ref.read(firestoreServiceProvider).toggleDisponibleProducto(
            uid: uid,
            productoId: producto.id,
            disponible: valor,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              valor
                  ? '"${producto.nombre}" marcado como Disponible'
                  : '"${producto.nombre}" marcado como Agotado por hoy',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al actualizar disponibilidad: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    }
  }

  Future<void> _reordenarProductos(
    List<Producto> listaActual,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) newIndex -= 1;

    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    final nuevaLista = List<Producto>.from(listaActual);
    final item = nuevaLista.removeAt(oldIndex);
    nuevaLista.insert(newIndex, item);

    try {
      await ref.read(firestoreServiceProvider).reordenarProductos(
            uid: uid,
            productos: nuevaLista,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al reordenar: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productosAsync = ref.watch(productosProvider);
    final categoriasAsync = ref.watch(categoriasProvider);

    final Map<String, String> categoriasMap = {
      for (final c in (categoriasAsync.value ?? [])) c.id: c.nombre,
    };

    final puedeReordenar = _filtroCategoriaId == null;

    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      appBar: AppBar(
        title: const Text('Productos y Precios'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Barra superior: Nuevo Producto + tip de cambio rápido
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          icon: const Icon(Icons.add_rounded, size: 20),
                          label: const Text(
                            'Cargar Nuevo Producto',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => EditarProductoScreen(
                                  categoriaIdInicial: _filtroCategoriaId,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Chips de filtro por categoría
              categoriasAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (categorias) {
                  if (categorias.isEmpty) return const SizedBox.shrink();
                  return SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: const Text('Todas (Ordenar ☰)'),
                            selected: _filtroCategoriaId == null,
                            selectedColor: JapandiColors.deepMoss,
                            backgroundColor: JapandiColors.oatStone,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: _filtroCategoriaId == null
                                  ? Colors.white
                                  : JapandiColors.sumiInk,
                              fontWeight: FontWeight.w600,
                            ),
                            onSelected: (_) {
                              setState(() => _filtroCategoriaId = null);
                            },
                          ),
                        ),
                        ...categorias.map((cat) {
                          final sel = _filtroCategoriaId == cat.id;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: FilterChip(
                              label: Text(cat.nombre),
                              selected: sel,
                              selectedColor: JapandiColors.deepMoss,
                              backgroundColor: JapandiColors.oatStone,
                              checkmarkColor: Colors.white,
                              labelStyle: TextStyle(
                                color: sel
                                    ? Colors.white
                                    : JapandiColors.sumiInk,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  _filtroCategoriaId = sel ? null : cat.id;
                                });
                              },
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                },
              ),

              // Banner informativo sobre edición rápida de precio y reordenamiento
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.touch_app_outlined,
                      size: 15,
                      color: JapandiColors.deepMoss,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        puedeReordenar
                            ? 'Tocá cualquier precio [\$ ✏️] para actualizarlo al instante o arrastrá desde ☰.'
                            : 'Tocá cualquier precio [\$ ✏️] para cambiarlo. Quitá el filtro para reordenar con ☰.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: JapandiColors.bambooGray,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Listado de Productos
              Expanded(
                child: productosAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                        color: JapandiColors.deepMoss),
                  ),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Text(
                        'Error al cargar productos: $e',
                        style:
                            const TextStyle(color: JapandiColors.terracottaError),
                      ),
                    ),
                  ),
                  data: (productos) {
                    final productosFiltrados = _filtroCategoriaId == null
                        ? productos
                        : productos
                            .where((p) => p.categoriaId == _filtroCategoriaId)
                            .toList();

                    if (productosFiltrados.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(22),
                                decoration: const BoxDecoration(
                                  color: JapandiColors.matchaSoft,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.local_cafe_outlined,
                                  size: 52,
                                  color: JapandiColors.deepMoss,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'No hay productos cargados',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: JapandiColors.sumiInk,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _filtroCategoriaId == null
                                    ? 'Cargá platos, cafés y precios para mostrarlos en tu carta digital.'
                                    : 'No hay productos en esta categoría.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: JapandiColors.bambooGray,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    if (puedeReordenar) {
                      return ReorderableListView.builder(
                        padding: const EdgeInsets.only(
                            left: 20, right: 20, top: 10, bottom: 84),
                        itemCount: productosFiltrados.length,
                        onReorder: (oldIndex, newIndex) => _reordenarProductos(
                            productosFiltrados, oldIndex, newIndex),
                        proxyDecorator: (child, index, animation) {
                          return Material(
                            elevation: 8,
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(18),
                            child: child,
                          );
                        },
                        itemBuilder: (context, index) {
                          final prod = productosFiltrados[index];
                          return Padding(
                            key: ValueKey(prod.id),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildProductoTile(
                              prod: prod,
                              categoriasMap: categoriasMap,
                              mostrarHandle: true,
                            ),
                          );
                        },
                      );
                    } else {
                      return ListView.builder(
                        padding: const EdgeInsets.only(
                            left: 20, right: 20, top: 10, bottom: 84),
                        itemCount: productosFiltrados.length,
                        itemBuilder: (context, index) {
                          final prod = productosFiltrados[index];
                          return Padding(
                            key: ValueKey(prod.id),
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildProductoTile(
                              prod: prod,
                              categoriasMap: categoriasMap,
                              mostrarHandle: false,
                            ),
                          );
                        },
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductoTile({
    required Producto prod,
    required Map<String, String> categoriasMap,
    required bool mostrarHandle,
  }) {
    final nombreCat = categoriasMap[prod.categoriaId] ?? 'Sin categoría';
    final tieneFoto = prod.fotoUrl.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: prod.disponible
            ? JapandiColors.ceramicWhite
            : JapandiColors.oatStone.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JapandiColors.stoneBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Miniatura o Emblema Tipográfico Japandi si no lleva foto
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 86,
              height: 86,
              color: tieneFoto
                  ? JapandiColors.oatStone
                  : JapandiColors.matchaSoft,
              child: tieneFoto
                  ? Image.network(
                      prod.fotoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.image_not_supported_outlined,
                        size: 28,
                        color: JapandiColors.mutedStone,
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Aa',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: JapandiColors.deepMoss,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: JapandiColors.ceramicWhite,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Celda Bento',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: JapandiColors.deepMoss,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: 14),

          // Datos del producto + Precio editable en 1 clic
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        prod.nombre,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: prod.disponible
                              ? JapandiColors.sumiInk
                              : JapandiColors.mutedStone,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Pastilla de Precio Editable en 1 Clic
                    Tooltip(
                      message: 'Tocá para cambiar el precio rápido',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: _procesando
                            ? null
                            : () => _editarPrecioRapido(prod),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: JapandiColors.yuzuSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: JapandiColors.yuzuCream),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatPrecio(prod.precioEnCentavos),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: JapandiColors.sumiInk,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.edit_outlined,
                                size: 13,
                                color: JapandiColors.deepMoss,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Categoría + Estado
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: JapandiColors.matchaSoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        nombreCat,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: JapandiColors.deepMoss,
                        ),
                      ),
                    ),
                    if (!prod.disponible)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: JapandiColors.sakuraSoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Agotado por hoy',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: JapandiColors.terracottaError,
                          ),
                        ),
                      ),
                  ],
                ),

                if (prod.descripcion.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    prod.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: JapandiColors.bambooGray,
                      fontSize: 12.5,
                    ),
                  ),
                ],

                const SizedBox(height: 8),

                // Acciones inferiores
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Transform.scale(
                          scale: 0.82,
                          child: Switch(
                            value: prod.disponible,
                            thumbColor:
                                WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) {
                                return JapandiColors.deepMoss;
                              }
                              return null;
                            }),
                            onChanged: _procesando
                                ? null
                                : (val) => _toggleDisponible(prod, val),
                          ),
                        ),
                        Text(
                          prod.disponible ? 'Disponible' : 'Agotado',
                          style: TextStyle(
                            fontSize: 12,
                            color: prod.disponible
                                ? JapandiColors.deepMoss
                                : JapandiColors.bambooGray,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          color: JapandiColors.sumiInk,
                          tooltip: 'Editar producto completo',
                          iconSize: 20,
                          constraints: const BoxConstraints(
                              minWidth: 34, minHeight: 34),
                          padding: EdgeInsets.zero,
                          onPressed: _procesando
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EditarProductoScreen(producto: prod),
                                    ),
                                  );
                                },
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          color: JapandiColors.terracottaError,
                          tooltip: 'Eliminar producto',
                          iconSize: 20,
                          constraints: const BoxConstraints(
                              minWidth: 34, minHeight: 34),
                          padding: EdgeInsets.zero,
                          onPressed: _procesando
                              ? null
                              : () => _eliminarProducto(prod),
                        ),
                        if (mostrarHandle) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.drag_handle_rounded,
                            color: JapandiColors.mutedStone,
                            size: 22,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
