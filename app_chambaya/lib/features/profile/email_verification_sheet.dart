import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';

class EmailVerificationSheet extends StatefulWidget {
  const EmailVerificationSheet({super.key, required this.api});

  final ApiClient api;

  @override
  State<EmailVerificationSheet> createState() => _EmailVerificationSheetState();
}

class _EmailVerificationSheetState extends State<EmailVerificationSheet> {
  final token = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    token.dispose();
    super.dispose();
  }

  Future<void> resend() async {
    setState(() => loading = true);
    try {
      await widget.api.post('/auth/resend-verification', {});
      if (mounted) showSnack(context, 'Te enviamos un código al correo.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> verify() async {
    setState(() => loading = true);
    try {
      await widget.api.post('/auth/verify-email', {'token': token.text.trim()});
      if (mounted) {
        showSnack(context, 'Correo verificado.');
        Navigator.of(context).pop(true);
      }
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo conectar con el backend.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Verificar correo',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text('Pega aquí el código enviado por Resend a tu correo.'),
          const SizedBox(height: 16),
          TextField(
            controller: token,
            decoration: const InputDecoration(
              labelText: 'Codigo de verificación',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: loading ? null : verify,
            icon: const Icon(Icons.verified_outlined),
            label: const Text('Verificar'),
          ),
          TextButton(
            onPressed: loading ? null : resend,
            child: const Text('Reenviar código'),
          ),
        ],
      ),
    );
  }
}
