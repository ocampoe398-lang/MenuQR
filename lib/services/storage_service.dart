import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Sube la foto a Firebase Storage y devuelve la URL de descarga.
  Future<String> subirFotoProducto({
    required String uid,
    required String productoId,
    required Uint8List bytes,
  }) async {
    try {
      final ref = _storage.ref().child('usuarios/$uid/productos/$productoId.jpg');
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'subidoPor': uid},
      );

      final uploadTask = await ref.putData(bytes, metadata);
      final url = await uploadTask.ref.getDownloadURL();
      return url;
    } catch (e) {
      debugPrint('Error al subir a Firebase Storage: $e');
      throw Exception('No se pudo subir la foto: $e');
    }
  }

  /// Sube el logo del negocio a Firebase Storage y devuelve la URL de descarga.
  Future<String> subirLogo({
    required String uid,
    required Uint8List bytes,
  }) async {
    try {
      final ref = _storage.ref().child('usuarios/$uid/logo.jpg');
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {'subidoPor': uid},
      );

      final uploadTask = await ref.putData(bytes, metadata);
      final url = await uploadTask.ref.getDownloadURL();
      return url;
    } catch (e) {
      debugPrint('Error al subir logo a Firebase Storage: $e');
      throw Exception('No se pudo subir el logo: $e');
    }
  }
}
