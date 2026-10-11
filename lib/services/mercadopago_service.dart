import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class MercadoPagoService {
  // Credenciales Oficiales de Producción de MenuQR Pagos
  static const String accessToken = 'APP_USR-1949897607528139-101101-2c64e7923cc56780480979b4170a6763-546093232';
  static const String publicKey = 'APP_USR-50870ef6-b941-4595-9d11-cf63821956fa';
  
  /// Precio mensual del Plan Full en pesos argentinos (ARS) para prueba real
  static const double precioMensual = 100.0;

  /// Crea una preferencia de pago en la API de Mercado Pago
  /// y devuelve el link oficial de checkout real (init_point).
  static Future<String?> crearPreferencia({
    required String uid,
    required String email,
    required String nombreNegocio,
  }) async {
    try {
      final url = Uri.parse('https://api.mercadopago.com/checkout/preferences');
      final headers = {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      };

      final body = jsonEncode({
        'items': [
          {
            'title': 'Suscripción MenuQR - Plan Full (1 Mes)',
            'description': 'Membresía mensual para $nombreNegocio',
            'quantity': 1,
            'currency_id': 'ARS',
            'unit_price': precioMensual,
          }
        ],
        'payer': {
          'email': email.isNotEmpty ? email : 'cliente@menuqr.com',
        },
        'external_reference': uid,
        'back_urls': {
          'success': 'https://menuqr-1298a.web.app/#/pago-exitoso',
          'failure': 'https://menuqr-1298a.web.app/#/pago-fallido',
          'pending': 'https://menuqr-1298a.web.app/#/pago-pendiente',
        },
        'auto_return': 'approved',
      });

      final response = await http.post(url, headers: headers, body: body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final String? initUrl = data['init_point'] as String?;
        final String? sandboxUrl = data['sandbox_init_point'] as String?;
        return initUrl ?? sandboxUrl;
      } else {
        debugPrint('Error Mercado Pago (${response.statusCode}): ${response.body}');
        return null;
      }
    } catch (e) {
      debugPrint('Excepción al conectar con Mercado Pago: $e');
      return null;
    }
  }

  /// Abre la pasarela de pago oficial de Mercado Pago en una nueva pestaña o navegador
  static Future<bool> abrirCheckout(String url) async {
    try {
      final uri = Uri.parse(url);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Error abriendo checkout: $e');
      return false;
    }
  }
}
