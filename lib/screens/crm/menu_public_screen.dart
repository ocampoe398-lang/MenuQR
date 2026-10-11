import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/categoria.dart';
import '../../models/producto.dart';
import '../../models/usuario.dart';
import '../../providers/auth_provider.dart';
import '../../providers/categorias_provider.dart';
import '../../providers/productos_provider.dart';
import '../../utils/formato.dart';

class MenuPublicScreen extends ConsumerStatefulWidget {
  final String? uid;
  const MenuPublicScreen({super.key, this.uid});

  @override
  ConsumerState<MenuPublicScreen> createState() => _MenuPublicScreenState();
}

class _MenuPublicScreenState extends ConsumerState<MenuPublicScreen> {
  String? _filtroCategoriaId;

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
        : const AsyncValue<Usuario?>.data(null);
    final perfil = perfilAsync.value;

    // Si el menú tiene un UID y ya cargó su estado comercial:
    if (widget.uid != null && perfilAsync.hasValue) {
      if (perfil == null || !perfil.activo) {
        return _buildMenuPausadoScreen(
          titulo: 'Menú No Disponible',
          mensaje: 'Este establecimiento ha pausado su carta digital temporalmente. Por favor consulta con el personal del local.',
        );
      }

      final ahora = DateTime.now();
      final vencimiento = perfil.planVencimiento ?? perfil.createdAt.add(const Duration(days: 7));
      if (ahora.isAfter(vencimiento)) {
        return _buildMenuPausadoScreen(
          titulo: 'Carta Digital en Pausa',
          mensaje: 'La carta digital de este local se encuentra temporalmente pausada. Consulta con el personal de mesa.',
        );
      }
    }

    // Solo categorías activas
    final List<Categoria> categorias = (categoriasAsync.value ?? [])
        .where((c) => c.activa)
        .toList();
        
    // Solo productos disponibles
    final List<Producto> productos = (productosAsync.value ?? [])
        .where((p) => p.disponible)
        .toList();

    // Group products by category ID
    final Map<String, List<Producto>> productosPorCategoria = {};
    for (final p in productos) {
      productosPorCategoria.putIfAbsent(p.categoriaId, () => []).add(p);
    }

    // Filtrar categorías según la selección actual
    final categoriasFiltradas = _filtroCategoriaId == null
        ? categorias
        : categorias.where((c) => c.id == _filtroCategoriaId).toList();

    final tituloBarra = perfil?.nombreNegocio.isNotEmpty == true
        ? perfil!.nombreNegocio
        : 'Menú Digital';

    return Scaffold(
      appBar: AppBar(title: Text(tituloBarra)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850),
          child: categorias.isEmpty
              ? const Center(child: Text('No hay categorías'))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                const SizedBox(height: 12),
                // Barra de filtros
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          label: const Text('Todas'),
                          selected: _filtroCategoriaId == null,
                          onSelected: (_) {
                            setState(() => _filtroCategoriaId = null);
                          },
                        ),
                      ),
                      ...categorias.map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text(cat.nombre),
                            selected: _filtroCategoriaId == cat.id,
                            onSelected: (_) {
                              setState(() {
                                _filtroCategoriaId =
                                    _filtroCategoriaId == cat.id ? null : cat.id;
                              });
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Lista de categorías y productos
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: categoriasFiltradas.length,
                    itemBuilder: (context, index) {
                      final cat = categoriasFiltradas[index];
                      final items = productosPorCategoria[cat.id] ?? [];
                      
                      // Si la categoría no tiene productos visibles y estamos filtrando por ella, 
                      // o en general, podríamos querer ocultarla si no hay items.
                      // Pero respetaremos mostrar el título igual, a menos que quieras ocultar vacías.
                      
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat.nombre,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 12),
                          if (items.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 24.0),
                              child: Text('No hay productos disponibles en esta categoría.', style: TextStyle(color: Colors.grey)),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.length,
                              separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                              itemBuilder: (ctx, i) {
                                final prod = items[i];
                                return Card(
                                  elevation: 1,
                                  margin: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Detalles del producto
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                prod.nombre,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                              ),
                                              if (prod.descripcion.isNotEmpty) ...[
                                                const SizedBox(height: 6),
                                                Text(
                                                  prod.descripcion,
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    height: 1.4,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                ),
                                              ],
                                              const SizedBox(height: 8),
                                              Text(
                                                formatPrecio(prod.precioEnCentavos),
                                                style: const TextStyle(
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        // Imagen del producto
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Container(
                                            width: 140,
                                            height: 140,
                                            color: Colors.grey.shade100,
                                            child: prod.fotoUrl.isNotEmpty
                                                ? Image.network(
                                                    prod.fotoUrl,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (c, e, s) => const Icon(Icons.image_not_supported, color: Colors.grey),
                                                  )
                                                : const Icon(Icons.restaurant, color: Colors.grey, size: 40),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          const SizedBox(height: 24),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
        ),
      ),
    );
  }

  Widget _buildMenuPausadoScreen({required String titulo, required String mensaje}) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAF8),
      appBar: AppBar(title: const Text('Menú Digital')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.store_mall_directory_outlined,
                  size: 64,
                  color: Colors.amber.shade800,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E1E2C),
                ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Text(
                  mensaje,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey.shade600,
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
