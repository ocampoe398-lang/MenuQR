import 'package:cloud_firestore/cloud_firestore.dart';

class Usuario {
  final String uid;
  final String nombre;
  final String email;
  final String nombreNegocio;
  final String logoUrl;
  final String whatsappNumero;
  final String eslogan;
  final String instagramUrl;
  final String mapsUrl;
  final String wifiRed;
  final String wifiPassword;
  final String temaCarta; // 'estandar' | 'noir' | 'sakura' | 'shibuya'
  final DateTime createdAt;
  final bool activo;
  final String plan; // 'free' | 'pro'
  final DateTime? planVencimiento;

  const Usuario({
    required this.uid,
    required this.nombre,
    required this.email,
    required this.nombreNegocio,
    required this.logoUrl,
    this.whatsappNumero = '',
    this.eslogan = '',
    this.instagramUrl = '',
    this.mapsUrl = '',
    this.wifiRed = '',
    this.wifiPassword = '',
    this.temaCarta = 'estandar',
    required this.createdAt,
    required this.activo,
    required this.plan,
    this.planVencimiento,
  });

  /// Crea un Usuario desde un documento de Firestore.
  factory Usuario.fromDoc(DocumentSnapshot doc) {
    final datos = doc.data() as Map<String, dynamic>;
    final planRaw = datos['plan'] as String? ?? 'prueba';
    final planFinal = (planRaw == 'free') ? 'prueba' : planRaw;
    final fechaCreacion =
        (datos['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final fechaVencimiento =
        (datos['planVencimiento'] as Timestamp?)?.toDate() ??
            fechaCreacion.add(const Duration(days: 7));

    return Usuario(
      uid: doc.id,
      nombre: datos['nombre'] as String? ?? '',
      email: datos['email'] as String? ?? '',
      nombreNegocio: datos['nombreNegocio'] as String? ?? '',
      logoUrl: datos['logoUrl'] as String? ?? '',
      whatsappNumero: datos['whatsappNumero'] as String? ?? '',
      eslogan: datos['eslogan'] as String? ?? '',
      instagramUrl: datos['instagramUrl'] as String? ?? '',
      mapsUrl: datos['mapsUrl'] as String? ?? '',
      wifiRed: datos['wifiRed'] as String? ?? '',
      wifiPassword: datos['wifiPassword'] as String? ?? '',
      temaCarta: datos['temaCarta'] as String? ?? 'estandar',
      createdAt: fechaCreacion,
      activo: datos['activo'] as bool? ?? true,
      plan: planFinal,
      planVencimiento: fechaVencimiento,
    );
  }

  /// Convierte el Usuario a un Map para guardar en Firestore.
  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'email': email,
      'nombreNegocio': nombreNegocio,
      'logoUrl': logoUrl,
      'whatsappNumero': whatsappNumero,
      'eslogan': eslogan,
      'instagramUrl': instagramUrl,
      'mapsUrl': mapsUrl,
      'wifiRed': wifiRed,
      'wifiPassword': wifiPassword,
      'temaCarta': temaCarta,
      'createdAt': Timestamp.fromDate(createdAt),
      'activo': activo,
      'plan': plan,
      'planVencimiento':
          planVencimiento != null ? Timestamp.fromDate(planVencimiento!) : null,
    };
  }

  /// Crea una copia con campos modificados.
  Usuario copyWith({
    String? nombre,
    String? email,
    String? nombreNegocio,
    String? logoUrl,
    String? whatsappNumero,
    String? eslogan,
    String? instagramUrl,
    String? mapsUrl,
    String? wifiRed,
    String? wifiPassword,
    String? temaCarta,
    bool? activo,
    String? plan,
    DateTime? planVencimiento,
  }) {
    return Usuario(
      uid: uid,
      nombre: nombre ?? this.nombre,
      email: email ?? this.email,
      nombreNegocio: nombreNegocio ?? this.nombreNegocio,
      logoUrl: logoUrl ?? this.logoUrl,
      whatsappNumero: whatsappNumero ?? this.whatsappNumero,
      eslogan: eslogan ?? this.eslogan,
      instagramUrl: instagramUrl ?? this.instagramUrl,
      mapsUrl: mapsUrl ?? this.mapsUrl,
      wifiRed: wifiRed ?? this.wifiRed,
      wifiPassword: wifiPassword ?? this.wifiPassword,
      temaCarta: temaCarta ?? this.temaCarta,
      createdAt: createdAt,
      activo: activo ?? this.activo,
      plan: plan ?? this.plan,
      planVencimiento: planVencimiento ?? this.planVencimiento,
    );
  }
}
