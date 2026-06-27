import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/facebook/facebook_auth_service.dart';
import '../../core/google/google_auth_service.dart';
import '../../core/network/api_client.dart';
import '../../core/session/app_session.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.api,
    required this.onAuthenticated,
  });

  final ApiClient api;
  final ValueChanged<AppSession> onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final googleAuth = GoogleAuthService();
  final facebookAuth = FacebookAuthService();
  bool registerMode = false;
  bool loading = false;
  bool googleLoading = false;
  bool facebookLoading = false;
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final emailText = email.text.trim();
    final passText = password.text;

    if (emailText.isEmpty || passText.isEmpty) {
      if (mounted) showSnack(context, 'Completa todos los campos.');
      return;
    }
    if (registerMode && name.text.trim().isEmpty) {
      if (mounted) showSnack(context, 'Ingresa tu nombre.');
      return;
    }

    setState(() => loading = true);
    try {
      final data = registerMode
          ? await widget.api.post('/auth/register', {
              'name': name.text.trim(),
              'email': emailText,
              'password': passText,
            })
          : await widget.api.post('/auth/login', {
              'email': emailText,
              'password': passText,
            });

      final session = AppSession(
        user: Map<String, dynamic>.from(data['user'] as Map),
        accessToken: data['accessToken'].toString(),
        refreshToken: data['refreshToken'].toString(),
      );
      widget.api.token = session.accessToken;
      widget.onAuthenticated(session);
    } on TimeoutException {
      if (mounted) {
        showSnack(
          context,
          'No se pudo conectar con ${widget.api.baseUrl}. Revisa IP, Wi-Fi y backend.',
        );
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> signInWithGoogle() async {
    setState(() => googleLoading = true);
    try {
      final idToken = await googleAuth.signInAndGetIdToken();
      final data = await widget.api
          .post('/auth/google', {'idToken': idToken})
          .timeout(const Duration(seconds: 15));
      final session = AppSession(
        user: Map<String, dynamic>.from(data['user'] as Map),
        accessToken: data['accessToken'].toString(),
        refreshToken: data['refreshToken'].toString(),
      );
      widget.api.token = session.accessToken;
      widget.onAuthenticated(session);
    } on TimeoutException {
      if (mounted) {
        showSnack(context, 'No se pudo conectar con ${widget.api.baseUrl}.');
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => googleLoading = false);
    }
  }

  Future<void> signInWithFacebook() async {
    setState(() => facebookLoading = true);
    try {
      final accessToken = await facebookAuth.signInAndGetAccessToken();
      final data = await widget.api
          .post('/auth/facebook', {'accessToken': accessToken})
          .timeout(const Duration(seconds: 15));
      final session = AppSession(
        user: Map<String, dynamic>.from(data['user'] as Map),
        accessToken: data['accessToken'].toString(),
        refreshToken: data['refreshToken'].toString(),
      );
      widget.api.token = session.accessToken;
      widget.onAuthenticated(session);
    } on TimeoutException {
      if (mounted) {
        showSnack(context, 'No se pudo conectar con ${widget.api.baseUrl}.');
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => facebookLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: FadeTransition(
                opacity: _fadeAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/logo.png',
                        width: 72,
                        height: 72,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'ChambaYa',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A66C2),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Trabajos, proveedores y mensajes en un solo lugar.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: const Color(0xFF666666),
                      ),
                    ),
                    const SizedBox(height: 32),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: registerMode
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: AppTextField(
                                key: const ValueKey('name'),
                                controller: name,
                                label: 'Nombre',
                                prefixIcon: Icons.person_outline,
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('empty-name')),
                    ),
                    AppTextField(
                      controller: email,
                      label: 'Correo electr\u00f3nico',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email_outlined,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: password,
                      label: 'Contrase\u00f1a',
                      obscureText: true,
                      prefixIcon: Icons.lock_outline,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: loading ? null : submit,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: loading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.login, size: 18),
                      label: Text(registerMode ? 'Crear cuenta' : 'Entrar'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'o',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF999999),
                            ),
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: googleLoading ? null : signInWithGoogle,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        side: const BorderSide(color: Color(0xFFE0DFD7)),
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF333333),
                      ),
                      icon: googleLoading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.g_mobiledata, size: 22),
                      label: const Text('Continuar con Google'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: facebookLoading ? null : signInWithFacebook,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        side: const BorderSide(color: Color(0xFFE0DFD7)),
                        backgroundColor: const Color(0xFF1877F2),
                        foregroundColor: Colors.white,
                      ),
                      icon: facebookLoading
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.facebook, size: 20),
                      label: const Text('Continuar con Facebook'),
                    ),
                    const SizedBox(height: 20),
                    TextButton(
                      onPressed: loading
                          ? null
                          : () => setState(() => registerMode = !registerMode),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF0A66C2),
                      ),
                      child: Text(
                        registerMode
                            ? '\u00bfYa tienes cuenta? Inicia sesi\u00f3n'
                            : '\u00bfNo tienes cuenta? Cr\u00e9ala aqu\u00ed',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
