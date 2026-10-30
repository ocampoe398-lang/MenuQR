import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../utils/japandi_theme.dart';
import '../../utils/responsive.dart';
import '../crm/menu_grid_screen.dart';
import '../sysadmin/sysadmin_wrapper.dart';
import 'recuperar_password_screen.dart';
import 'registro_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _contrasenaController = TextEditingController();

  bool _cargando = false;
  bool _verContrasena = false;

  @override
  void dispose() {
    _emailController.dispose();
    _contrasenaController.dispose();
    super.dispose();
  }

  Future<void> _iniciarSesion() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _cargando = true);
    try {
      await ref.read(authServiceProvider).login(
            email: _emailController.text,
            contrasena: _contrasenaController.text,
          );
      if (mounted) {
        final email = FirebaseAuth.instance.currentUser?.email;
        if (email == 'ocampoe398@gmail.com') {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const SysadminWrapper()),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const MenuGridScreen()),
          );
        }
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
            content: Text('Error al iniciar sesión: $e'),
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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
            child: ConstrainedBox(
              // AGENTS.md §7: En web card centrada max-width 400px
              constraints: BoxConstraints(
                maxWidth: esWeb ? 400 : double.infinity,
              ),
              child: Container(
                padding: EdgeInsets.all(esWeb ? 32 : 24),
                decoration: BoxDecoration(
                  color: JapandiColors.ceramicWhite,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: JapandiColors.stoneBorder),
                  boxShadow: [
                    BoxShadow(
                      color: JapandiColors.sumiInk.withValues(alpha: 0.04),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: _ContenidoLogin(
                  formKey: _formKey,
                  emailController: _emailController,
                  contrasenaController: _contrasenaController,
                  cargando: _cargando,
                  verContrasena: _verContrasena,
                  onToggleContrasena: () =>
                      setState(() => _verContrasena = !_verContrasena),
                  onLogin: _iniciarSesion,
                  onIrRegistro: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const RegistroScreen()),
                  ),
                  onIrRecuperar: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const RecuperarPasswordScreen()),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContenidoLogin extends StatelessWidget {
  const _ContenidoLogin({
    required this.formKey,
    required this.emailController,
    required this.contrasenaController,
    required this.cargando,
    required this.verContrasena,
    required this.onToggleContrasena,
    required this.onLogin,
    required this.onIrRegistro,
    required this.onIrRecuperar,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController contrasenaController;
  final bool cargando;
  final bool verContrasena;
  final VoidCallback onToggleContrasena;
  final VoidCallback onLogin;
  final VoidCallback onIrRegistro;
  final VoidCallback onIrRecuperar;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Emblema Japandi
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
                Icons.local_cafe_outlined,
                size: 32,
                color: JapandiColors.deepMoss,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'MenuQR',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: JapandiColors.sumiInk,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Gestión gastronómica serena, simple y en tiempo real',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: JapandiColors.bambooGray,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 32),

          // Campo email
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
            textInputAction: TextInputAction.next,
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
          const SizedBox(height: 18),

          // Campo contraseña
          const Text(
            'Contraseña',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: JapandiColors.sumiInk,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: contrasenaController,
            obscureText: !verContrasena,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onLogin(),
            decoration: InputDecoration(
              hintText: '••••••••',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: verContrasena
                    ? 'Ocultar contraseña'
                    : 'Mostrar contraseña',
                icon: Icon(
                  verContrasena
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: onToggleContrasena,
              ),
            ),
            validator: (valor) {
              if (valor == null || valor.isEmpty) {
                return 'Ingresá tu contraseña';
              }
              if (valor.length < 6) {
                return 'La contraseña debe tener al menos 6 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 6),

          // Olvidaste contraseña
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onIrRecuperar,
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
          const SizedBox(height: 12),

          // Botón iniciar sesión
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: cargando ? null : onLogin,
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
                      'Ingresar a mi Local',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 24),

          // Bloque Sakura de Registro
          InkWell(
            onTap: onIrRegistro,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: JapandiColors.sakuraSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: JapandiColors.sakuraClay),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      '¿Nuevo en MenuQR? Creá tu carta gratis →',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: JapandiColors.sumiInk,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
