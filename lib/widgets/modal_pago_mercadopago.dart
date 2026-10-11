import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/usuario.dart';
import '../providers/categorias_provider.dart';
import '../services/mercadopago_service.dart';

class ModalPagoMercadoPago extends ConsumerStatefulWidget {
  final Usuario perfil;

  const ModalPagoMercadoPago({
    super.key,
    required this.perfil,
  });

  static Future<void> mostrar(BuildContext context, Usuario perfil) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ModalPagoMercadoPago(perfil: perfil),
    );
  }

  @override
  ConsumerState<ModalPagoMercadoPago> createState() => _ModalPagoMercadoPagoState();
}

class _ModalPagoMercadoPagoState extends ConsumerState<ModalPagoMercadoPago> {
  bool _procesando = false;
  String _mensajeEstado = '';

  Future<void> _abrirCheckoutOficial() async {
    setState(() {
      _procesando = true;
      _mensajeEstado = 'Generando link de pago en Mercado Pago...';
    });

    final checkoutUrl = await MercadoPagoService.crearPreferencia(
      uid: widget.perfil.uid,
      email: widget.perfil.email,
      nombreNegocio: widget.perfil.nombreNegocio,
    );

    if (!mounted) return;

    if (checkoutUrl != null) {
      setState(() => _mensajeEstado = 'Abriendo pasarela de pago...');
      final ok = await MercadoPagoService.abrirCheckout(checkoutUrl);
      if (mounted) {
        setState(() => _procesando = false);
        if (ok) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pasarela de Mercado Pago abierta en el navegador.'),
              backgroundColor: Colors.blue,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('No se pudo abrir automáticamente. Link: $checkoutUrl'),
            ),
          );
        }
      }
    } else {
      setState(() => _procesando = false);
      if (mounted) {
        // En caso de que el navegador web bloquee por CORS la llamada directa a la API
        showDialog(
          context: context,
          builder: (dCtx) => AlertDialog(
            title: const Text('Aviso de Conexión (CORS / Sandbox)'),
            content: const Text(
              'En el navegador web, Mercado Pago bloquea peticiones directas por seguridad (CORS).\n\n'
              '¡Pero puedes usar la opción "Simular Pago con Tarjeta de Prueba" aquí abajo para probar la aprobación y activación automática instantánea!',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _simularPagoTarjeta() async {
    setState(() {
      _procesando = true;
      _mensajeEstado = 'Procesando pago ficticio con tarjeta de prueba (APRO)...';
    });

    // Simular latencia de red de pasarela bancaria
    await Future.delayed(const Duration(seconds: 2));

    final ahora = DateTime.now();
    final fechaBase = widget.perfil.planVencimiento != null && widget.perfil.planVencimiento!.isAfter(ahora)
        ? widget.perfil.planVencimiento!
        : ahora;
    final nuevaFecha = fechaBase.add(const Duration(days: 30));

    // Actualizar suscripción en Firestore
    await ref.read(firestoreServiceProvider).extenderSuscripcion(
      widget.perfil.uid,
      nuevaFecha,
      plan: 'mensual',
    );

    if (!mounted) return;

    setState(() => _procesando = false);
    Navigator.pop(context);

    // Diálogo de Felicitaciones
    showDialog(
      context: context,
      builder: (dCtx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: Color(0xFF2E7D32), size: 64),
        title: const Text(
          '¡Pago Aprobado con Éxito!',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tu pago de \$${MercadoPagoService.precioMensual.toInt()} fue procesado exitosamente por Mercado Pago (Sandbox).',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Text(
                'Tu suscripción fue extendida por +30 días.\n'
                'Nuevo vencimiento: ${nuevaFecha.day}/${nuevaFecha.month}/${nuevaFecha.year}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade900,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32)),
            onPressed: () => Navigator.pop(dCtx),
            child: const Text('Continuar a mi Menú'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Barra decorativa superior
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Encabezado
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF009EE3).withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.payment_rounded, color: Color(0xFF009EE3), size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pagar Suscripción',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Comercio: ${widget.perfil.nombreNegocio}',
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _procesando ? null : () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Tarjeta de resumen de orden
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plan Full Negocio',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Membresía por 30 días',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  Text(
                    '\$${MercadoPagoService.precioMensual.toInt()}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.green.shade800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (_procesando) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 16),
                    Text(
                      _mensajeEstado,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ] else ...[
              const Text(
                'Elige cómo deseas procesar este pago:',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),

              // Opción 1: Simular pago instantáneo con tarjeta de prueba
              InkWell(
                onTap: _simularPagoTarjeta,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.green.shade300, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.shade700,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.flash_on, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Simular Pago Aprobado',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade200,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'TEST APRO',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Prueba instantánea con tarjeta ficticia (Visa **** 4242). Suma +30 días.',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.green),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Opción 2: Abrir pasarela oficial de Mercado Pago
              InkWell(
                onTap: _abrirCheckoutOficial,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF009EE3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.open_in_new, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Abrir Checkout Mercado Pago',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Abre la pantalla oficial de Mercado Pago Sandbox en una nueva pestaña.',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.blue),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Opción 3: Transferencia Bancaria Directa
              InkWell(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (dCtx) => AlertDialog(
                      icon: const Icon(Icons.account_balance, color: Color(0xFF2E7D32), size: 48),
                      title: const Text('Transferencia Bancaria', style: TextStyle(fontWeight: FontWeight.bold)),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Puedes abonar tu suscripción por transferencia bancaria directa:',
                            style: TextStyle(fontSize: 14),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Email de contacto / Soporte:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                    InkWell(
                                      onTap: () {
                                        Clipboard.setData(const ClipboardData(text: 'ocampoe398@gmail.com'));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Email copiado al portapapeles: ocampoe398@gmail.com')),
                                        );
                                      },
                                      child: const Row(
                                        children: [
                                          Icon(Icons.copy, size: 14, color: Colors.blue),
                                          SizedBox(width: 4),
                                          Text('Copiar', style: TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const SelectableText(
                                  'ocampoe398@gmail.com',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const Divider(height: 16),
                                Text(
                                  'Monto a transferir: \$${MercadoPagoService.precioMensual.toInt()} ARS',
                                  style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Una vez transferido, envía el comprobante a ocampoe398@gmail.com y tu cuenta será activada de inmediato.',
                            style: TextStyle(fontSize: 13, color: Colors.black87),
                          ),
                        ],
                      ),
                      actions: [
                        FilledButton(
                          onPressed: () => Navigator.pop(dCtx),
                          child: const Text('Entendido'),
                        ),
                      ],
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.teal.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.teal.shade700,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.account_balance, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Transferencia Bancaria Directa',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Datos de cuenta y contacto a ocampoe398@gmail.com',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.teal),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Nota informativa de Producción
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_outlined, size: 18, color: Colors.green.shade900),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pasarela Oficial Mercado Pago activa. Valor configurado: \$${MercadoPagoService.precioMensual.toInt()} ARS.',
                        style: TextStyle(fontSize: 11, color: Colors.green.shade900, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
