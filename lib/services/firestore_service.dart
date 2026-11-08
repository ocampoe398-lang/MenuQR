import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/categoria.dart';
import '../models/producto.dart';
import '../models/usuario.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // -------------------------------------------------------------
  // ADMINISTRACIÓN GLOBAL
  // -------------------------------------------------------------

  /// Retorna todos los usuarios registrados en la plataforma.
  Stream<List<Usuario>> streamTodosLosUsuarios() {
    return _firestore
        .collection('usuarios')
        .snapshots()
        .map((snapshot) {
      final usuarios = snapshot.docs.map((doc) => Usuario.fromDoc(doc)).toList();
      // Ordenamos localmente para que los usuarios antiguos que quizá no
      // tenían bien configurado el campo createdAt no desaparezcan de la lista.
      usuarios.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return usuarios;
    });
  }

  /// Cambia el estado de una cuenta (Activa / Bloqueada)
  Future<void> toggleEstadoUsuario(String uid, bool activo) async {
    await _firestore.collection('usuarios').doc(uid).update({'activo': activo});
  }

  /// Elimina los datos del usuario (Soft-delete comercial)
  Future<void> eliminarUsuario(String uid) async {
    await _firestore.collection('usuarios').doc(uid).delete();
  }

  /// Extiende la fecha de vencimiento y plan de un usuario
  Future<void> extenderSuscripcion(
    String uid,
    DateTime nuevaFecha, {
    String plan = 'activo',
  }) async {
    await _firestore.collection('usuarios').doc(uid).update({
      'planVencimiento': Timestamp.fromDate(nuevaFecha),
      'plan': plan,
      'activo': true,
    });
  }

  // -------------------------------------------------------------
  // CATEGORÍAS
  // -------------------------------------------------------------
  CollectionReference<Map<String, dynamic>> _categoriasRef(String uid) {
    return _firestore.collection('usuarios').doc(uid).collection('categorias');
  }

  /// Retorna un Stream con todas las categorías ordenadas por 'orden'.
  Stream<List<Categoria>> streamCategorias(String uid) {
    return _categoriasRef(uid)
        .orderBy('orden', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => Categoria.fromDoc(doc)).toList();
    });
  }

  /// Crea una nueva categoría.
  Future<void> crearCategoria({
    required String uid,
    required String nombre,
    int? orden,
  }) async {
    final categoriasCol = _categoriasRef(uid);
    int ordenFinal = orden ?? 0;

    if (orden == null) {
      final snapshot = await categoriasCol.orderBy('orden', descending: true).limit(1).get();
      if (snapshot.docs.isNotEmpty) {
        final maxOrden = (snapshot.docs.first.data()['orden'] as num?)?.toInt() ?? 0;
        ordenFinal = maxOrden + 1;
      }
    }

    await categoriasCol.add({
      'nombre': nombre.trim(),
      'orden': ordenFinal,
      'activa': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Actualiza los datos de una categoría.
  Future<void> actualizarCategoria({
    required String uid,
    required String categoriaId,
    String? nombre,
    int? orden,
    bool? activa,
  }) async {
    final data = <String, dynamic>{};
    if (nombre != null) data['nombre'] = nombre.trim();
    if (orden != null) data['orden'] = orden;
    if (activa != null) data['activa'] = activa;

    if (data.isNotEmpty) {
      await _categoriasRef(uid).doc(categoriaId).update(data);
    }
  }

  /// Alterna el estado activo/inactivo (soft-delete).
  Future<void> toggleActivaCategoria({
    required String uid,
    required String categoriaId,
    required bool activa,
  }) async {
    await _categoriasRef(uid).doc(categoriaId).update({'activa': activa});
  }

  /// Elimina una categoría.
  Future<void> eliminarCategoria({
    required String uid,
    required String categoriaId,
  }) async {
    await _categoriasRef(uid).doc(categoriaId).delete();
  }

  /// Reordena categorías actualizando el campo 'orden' en lote (batch).
  Future<void> reordenarCategorias({
    required String uid,
    required List<Categoria> categorias,
  }) async {
    final batch = _firestore.batch();
    for (int i = 0; i < categorias.length; i++) {
      final ref = _categoriasRef(uid).doc(categorias[i].id);
      batch.update(ref, {'orden': i});
    }
    await batch.commit();
  }

  // -------------------------------------------------------------
  // PRODUCTOS
  // -------------------------------------------------------------
  CollectionReference<Map<String, dynamic>> _productosRef(String uid) {
    return _firestore.collection('usuarios').doc(uid).collection('productos');
  }

  /// Retorna un Stream con todos los productos de un usuario.
  Stream<List<Producto>> streamProductos(String uid, {String? categoriaId}) {
    Query<Map<String, dynamic>> query = _productosRef(uid).orderBy('orden', descending: false);
    if (categoriaId != null && categoriaId.isNotEmpty) {
      query = query.where('categoriaId', isEqualTo: categoriaId);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => Producto.fromDoc(doc)).toList();
    });
  }

  /// Crea un nuevo producto y devuelve el ID generado.
  Future<String> crearProducto({
    required String uid,
    required String nombre,
    required String descripcion,
    required int precioEnCentavos,
    required String categoriaId,
    String fotoUrl = '',
    int? orden,
  }) async {
    final col = _productosRef(uid);
    int ordenFinal = orden ?? 0;

    if (orden == null) {
      final snapshot = await col.orderBy('orden', descending: true).limit(1).get();
      if (snapshot.docs.isNotEmpty) {
        final maxOrden = (snapshot.docs.first.data()['orden'] as num?)?.toInt() ?? 0;
        ordenFinal = maxOrden + 1;
      }
    }

    final docRef = await col.add({
      'nombre': nombre.trim(),
      'descripcion': descripcion.trim(),
      'precioEnCentavos': precioEnCentavos,
      'categoriaId': categoriaId,
      'fotoUrl': fotoUrl,
      'disponible': true,
      'orden': ordenFinal,
      'createdAt': FieldValue.serverTimestamp(),
    });

    return docRef.id;
  }

  /// Actualiza un producto existente.
  Future<void> actualizarProducto({
    required String uid,
    required String productoId,
    String? nombre,
    String? descripcion,
    int? precioEnCentavos,
    String? categoriaId,
    String? fotoUrl,
    bool? disponible,
    int? orden,
  }) async {
    final data = <String, dynamic>{};
    if (nombre != null) data['nombre'] = nombre.trim();
    if (descripcion != null) data['descripcion'] = descripcion.trim();
    if (precioEnCentavos != null) data['precioEnCentavos'] = precioEnCentavos;
    if (categoriaId != null) data['categoriaId'] = categoriaId;
    if (fotoUrl != null) data['fotoUrl'] = fotoUrl;
    if (disponible != null) data['disponible'] = disponible;
    if (orden != null) data['orden'] = orden;

    if (data.isNotEmpty) {
      await _productosRef(uid).doc(productoId).update(data);
    }
  }

  /// Alterna la disponibilidad del producto (disponible/agotado).
  Future<void> toggleDisponibleProducto({
    required String uid,
    required String productoId,
    required bool disponible,
  }) async {
    await _productosRef(uid).doc(productoId).update({'disponible': disponible});
  }

  /// Elimina físicamente un producto.
  Future<void> eliminarProducto({
    required String uid,
    required String productoId,
  }) async {
    await _productosRef(uid).doc(productoId).delete();
  }

  /// Reordena productos actualizando el campo 'orden' en lote (batch).
  /// Recibe la lista ya reordenada y asigna índices 0, 1, 2...
  Future<void> reordenarProductos({
    required String uid,
    required List<Producto> productos,
  }) async {
    final batch = _firestore.batch();
    for (int i = 0; i < productos.length; i++) {
      final ref = _productosRef(uid).doc(productos[i].id);
      batch.update(ref, {'orden': i});
    }
    await batch.commit();
  }

  // -------------------------------------------------------------
  // PERFIL DE USUARIO
  // -------------------------------------------------------------

  /// Retorna un Stream con el perfil del usuario logueado en tiempo real.
  Stream<Usuario?> streamPerfil(String uid) {
    return _firestore
        .collection('usuarios')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? Usuario.fromDoc(doc) : null);
  }

  /// Actualiza los campos editables del perfil del usuario.
  Future<void> actualizarPerfil({
    required String uid,
    String? nombre,
    String? nombreNegocio,
    String? logoUrl,
    String? whatsappNumero,
    String? eslogan,
    String? instagramUrl,
    String? mapsUrl,
    String? wifiRed,
    String? wifiPassword,
    String? temaCarta,
  }) async {
    final data = <String, dynamic>{};
    if (nombre != null) data['nombre'] = nombre.trim();
    if (nombreNegocio != null) data['nombreNegocio'] = nombreNegocio.trim();
    if (logoUrl != null) data['logoUrl'] = logoUrl;
    if (whatsappNumero != null) data['whatsappNumero'] = whatsappNumero.trim();
    if (eslogan != null) data['eslogan'] = eslogan.trim();
    if (instagramUrl != null) data['instagramUrl'] = instagramUrl.trim();
    if (mapsUrl != null) data['mapsUrl'] = mapsUrl.trim();
    if (wifiRed != null) data['wifiRed'] = wifiRed.trim();
    if (wifiPassword != null) data['wifiPassword'] = wifiPassword.trim();
    if (temaCarta != null) data['temaCarta'] = temaCarta.trim();

    if (data.isNotEmpty) {
      await _firestore.collection('usuarios').doc(uid).update(data);
    }
  }
}
