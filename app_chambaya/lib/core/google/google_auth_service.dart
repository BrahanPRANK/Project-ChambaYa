import 'dart:async';

import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';

class GoogleAuthFailure implements Exception {
  GoogleAuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class GoogleAuthService {
  GoogleAuthService();

  bool _initialized = false;

  Future<String> signInAndGetIdToken() async {
    try {
      if (!_initialized) {
        await GoogleSignIn.instance
            .initialize(serverClientId: googleServerClientId)
            .timeout(const Duration(seconds: 15));
        _initialized = true;
      }

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw GoogleAuthFailure(
          'Google Sign-In no esta disponible en esta plataforma.',
        );
      }

      final account = await GoogleSignIn.instance.authenticate().timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          throw GoogleAuthFailure(
            'Google no respondio a tiempo. Cierra el selector de cuenta y vuelve a intentar.',
          );
        },
      );

      final auth = account.authentication;
      final idToken = auth.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw GoogleAuthFailure(
          'Google no devolvio idToken. Revisa que GOOGLE_SERVER_CLIENT_ID sea el Web Client ID.',
        );
      }

      return idToken;
    } on TimeoutException {
      throw GoogleAuthFailure('Google no respondio a tiempo.');
    } on GoogleSignInException catch (error) {
      final code = error.code.name;
      if (code == 'canceled') {
        throw GoogleAuthFailure('Inicio con Google cancelado.');
      }
      throw GoogleAuthFailure(
        'Google fallo ($code). Revisa en Google Cloud el OAuth Android: package com.chambaya.app y SHA-1 debug.',
      );
    } catch (error) {
      if (error is GoogleAuthFailure) rethrow;
      throw GoogleAuthFailure('No se pudo iniciar con Google: $error');
    }
  }
}
