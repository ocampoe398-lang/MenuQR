import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/categoria.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../utils/japandi_theme.dart';

class CategoriasScreen extends ConsumerStatefulWidget {
  const CategoriasScreen({super.key});

  @override
  ConsumerState<CategoriasScreen> createState() => _CategoriasScreenState();
}

class _CategoriasScreenState extends ConsumerState<CategoriasScreen> {
  bool _procesando = false;

  void _mostrarDialogoCrearOEditar([Categoria? categoria]) {
    final esEdicion = categoria != null;
    final textController = TextEditingController(text: categoria?.nombre ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(esEdicion ? 'Editar categoría' : 'Nueva categoría'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nombre de la sección en la carta',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: JapandiColors.bambooGray,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: textController,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Ej: Cafetería de Especialidad, Almuerzos, Dulces',
                ),
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'Por favor ingresá un nombre';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final nuevoNombre = textController.text.trim();
              Navigator.of(dialogCtx).pop();

              final uid = ref.read(authServiceProvider).usuarioActual?.uid;
              if (uid == null) return;

              final firestoreService = ref.read(firestoreServiceProvider);

              setState(() => _procesando = true);
              try {
                if (esEdicion) {
                  await firestoreService.actualizarCategoria(
                    uid: uid,
                    categoriaId: categoria.id,
                    nombre: nuevoNombre,
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Categoría actualizada con éxito'),
                      ),
                    );
                  }
                } else {
                  await firestoreService.crearCategoria(
                    uid: uid,
                    nombre: nuevoNombre,
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Categoría creada con éxito'),
                      ),
                    );
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error al guardar categoría: $e'),
                      backgroundColor: JapandiColors.terracottaError,
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => _procesando = false);
              }
            },
            child: Text(esEdicion ? 'Guardar' : 'Crear'),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleEstado(Categoria categoria, bool nuevoEstado) async {
    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    try {
      await ref.read(firestoreServiceProvider).toggleActivaCategoria(
            uid: uid,
            categoriaId: categoria.id,
            activa: nuevoEstado,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nuevoEstado
                  ? 'Categoría "${categoria.nombre}" visible en la carta'
                  : 'Categoría "${categoria.nombre}" oculta en la carta',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cambiar estado: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    }
  }

  Future<void> _confirmarEliminar(Categoria categoria) async {
    // AGENTS.md §9: Diálogo estándar de borrado físico
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: const Text(
          '¿Estás seguro? Esta acción no se puede deshacer.',
        ),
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
      await ref.read(firestoreServiceProvider).eliminarCategoria(
            uid: uid,
            categoriaId: categoria.id,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Categoría "${categoria.nombre}" eliminada'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al eliminar categoría: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _reordenarCategorias(
    List<Categoria> listaActual,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) newIndex -= 1;

    final uid = ref.read(authServiceProvider).usuarioActual?.uid;
    if (uid == null) return;

    final nuevaLista = List<Categoria>.from(listaActual);
    final item = nuevaLista.removeAt(oldIndex);
    nuevaLista.insert(newIndex, item);

    try {
      await ref.read(firestoreServiceProvider).reordenarCategorias(
            uid: uid,
            categorias: nuevaLista,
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
    final categoriasAsync = ref.watch(categoriasProvider);

    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      appBar: AppBar(
        title: const Text('Categorías del Menú'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _procesando ? null : () => _mostrarDialogoCrearOEditar(),
        backgroundColor: JapandiColors.deepMoss,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Nueva Categoría',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: categoriasAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: JapandiColors.deepMoss),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'Error al cargar categorías: $e',
              textAlign: TextAlign.center,
              style: const TextStyle(color: JapandiColors.terracottaError),
            ),
          ),
        ),
        data: (categorias) {
          if (categorias.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: const BoxDecoration(
                        color: JapandiColors.yuzuSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.folder_copy_outlined,
                        size: 52,
                        color: JapandiColors.deepMoss,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'No tenés categorías creadas',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: JapandiColors.sumiInk,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Creá secciones como "Cafetería de Especialidad", "Almuerzos" o "Pastelería" para organizar tu carta.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: JapandiColors.bambooGray,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => _mostrarDialogoCrearOEditar(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Crear mi primera categoría'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: JapandiColors.oatStone,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.drag_indicator_rounded,
                              size: 18, color: JapandiColors.deepMoss),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Arrastrá desde el ícono ☰ para ordenar cómo aparecen las secciones en tu carta digital.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: JapandiColors.sumiInk,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.only(
                        left: 18,
                        right: 18,
                        top: 6,
                        bottom: 92,
                      ),
                      itemCount: categorias.length,
                      onReorder: (oldIndex, newIndex) =>
                          _reordenarCategorias(categorias, oldIndex, newIndex),
                      proxyDecorator: (child, index, animation) {
                        return Material(
                          elevation: 8,
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          child: child,
                        );
                      },
                      itemBuilder: (context, index) {
                        final cat = categorias[index];
                        return Padding(
                          key: ValueKey(cat.id),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: cat.activa
                                  ? JapandiColors.ceramicWhite
                                  : JapandiColors.oatStone,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: JapandiColors.stoneBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: cat.activa
                                        ? JapandiColors.matchaSoft
                                        : JapandiColors.hinokiPaper,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${index + 1}'.padLeft(2, '0'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: cat.activa
                                          ? JapandiColors.deepMoss
                                          : JapandiColors.mutedStone,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cat.nombre,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: cat.activa
                                              ? JapandiColors.sumiInk
                                              : JapandiColors.mutedStone,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        cat.activa
                                            ? 'Visible en la carta pública'
                                            : 'Oculta temporalmente',
                                        style: TextStyle(
                                          color: cat.activa
                                              ? JapandiColors.deepMoss
                                              : JapandiColors.bambooGray,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: cat.activa,
                                  thumbColor:
                                      WidgetStateProperty.resolveWith((states) {
                                    if (states.contains(WidgetState.selected)) {
                                      return JapandiColors.deepMoss;
                                    }
                                    return null;
                                  }),
                                  onChanged: _procesando
                                      ? null
                                      : (val) => _toggleEstado(cat, val),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.edit_outlined, size: 20),
                                  tooltip: 'Editar nombre',
                                  color: JapandiColors.sumiInk,
                                  onPressed: _procesando
                                      ? null
                                      : () => _mostrarDialogoCrearOEditar(cat),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: JapandiColors.terracottaError,
                                    size: 20,
                                  ),
                                  tooltip: 'Eliminar',
                                  onPressed: _procesando
                                      ? null
                                      : () => _confirmarEliminar(cat),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.drag_handle_rounded,
                                  color: JapandiColors.mutedStone,
                                  size: 22,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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
}
