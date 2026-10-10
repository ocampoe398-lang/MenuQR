import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/usuario.dart';
import 'categorias_provider.dart'; // Para reutilizar firestoreServiceProvider

final todosLosUsuariosProvider = StreamProvider<List<Usuario>>((ref) {
  final firestoreService = ref.watch(firestoreServiceProvider);
  return firestoreService.streamTodosLosUsuarios();
});
