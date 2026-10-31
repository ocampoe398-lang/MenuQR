import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../utils/japandi_theme.dart';
import '../../utils/responsive.dart';

class RecuperarPasswordScreen extends ConsumerStatefulWidget {
  const RecuperarPasswordScreen({super.key});

  @override
  ConsumerState<RecuperarPasswordScreen> createState() =>
      _RecuperarPasswordScreenState();
}

class _RecuperarPasswordScreenState
    extends ConsumerState<RecuperarPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _cargando = false;
  bool _emailEnviado = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _enviarEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);
    try {
      await ref.read(authServiceProvider).recuperarContrasena(
            _emailController.text,
          );
      if (mounted) {
        setState(() => _emailEnviado = true);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AuthService.mensajeDeError(e.code)),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al enviar el email: $e'),
            backgroundColor: JapandiColors.terracottaError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JapandiColors.hinokiPaper,
      appBar: AppBar(
        title: const Text('Recuperar acceso'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: esWeb ? 400 : double.infinity,
              ),
              child: Container(
                padding: EdgeInsets.all(esWeb ? 32 : 24),
                decoration: BoxDecoration(
                  color: JapandiColors.ceramicWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: JapandiColors.stoneBorder),
                ),
                child: _emailEnviado
                    ? _ConfirmacionEnviada(
                        email: _emailController.text,
                        onVolver: () => Navigator.of(context).pop(),
                      )
                    : _FormularioRecuperar(
                        formKey: _formKey,
                        emailController: _emailController,
                        cargando: _cargando,
                        onEnviar: _enviarEmail,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormularioRecuperar extends StatelessWidget {
  const _FormularioRecuperar({
    required this.formKey,
    required this.emailController,
    required this.cargando,
    required this.onEnviar,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final bool cargando;
  final VoidCallback onEnviar;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: JapandiColors.yuzuSoft,
                shape: BoxShape.circle,
                border: Border.all(color: JapandiColors.yuzuCream, width: 1.5),
              ),
              child: const Icon(
                Icons.lock_reset_rounded,
                size: 30,
                color: JapandiColors.deepMoss,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Restablecer contraseña',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: JapandiColors.sumiInk,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ingresá el correo de tu local y te enviaremos un enlace seguro para crear una nueva contraseña.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: JapandiColors.bambooGray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Correo electrónico',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: JapandiColors.sumiInk,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onEnviar(),
            decoration: const InputDecoration(
              hintText: 'ejemplo@tucafeteria.com',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
            validator: (valor) {
              if (valor == null || valor.trim().isEmpty) {
                return 'Ingresá tu email';
              }
              if (!valor.contains('@')) {
                return 'El email no es válido';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: cargando ? null : onEnviar,
              child: cargando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Enviar enlace de recuperación',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmacionEnviada extends StatelessWidget {
  const _ConfirmacionEnviada({
    required this.email,
    required this.onVolver,
  });

  final String email;
  final VoidCallback onVolver;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: JapandiColors.matchaSoft,
              shape: BoxShape.circle,
              border: Border.all(color: JapandiColors.matchaMist, width: 1.5),
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              size: 32,
              color: JapandiColors.deepMoss,
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          '¡Enlace enviado!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: JapandiColors.sumiInk,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Revisá tu bandeja de entrada en\n$email',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: JapandiColors.bambooGray,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: onVolver,
            child: const Text(
              'Volver al inicio de sesión',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
