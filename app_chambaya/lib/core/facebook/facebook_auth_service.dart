import 'dart:async';

import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

class FacebookAuthFailure implements Exception {
  FacebookAuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

class FacebookAuthService {
  Future<String> signInAndGetAccessToken() async {
    try {
      final result = await FacebookAuth.instance
          .login(
            permissions: const ['public_profile'],
            loginBehavior: LoginBehavior.nativeWithFallback,
          )
          .timeout(const Duration(seconds: 45));

      if (result.status == LoginStatus.cancelled) {
        throw FacebookAuthFailure('Inicio con Facebook cancelado.');
      }

      if (result.status != LoginStatus.success) {
        throw FacebookAuthFailure(
          result.message ?? 'No se pudo iniciar con Facebook.',
        );
      }

      final token = result.accessToken?.tokenString;
      if (token == null || token.isEmpty) {
        throw FacebookAuthFailure('Facebook no devolvio accessToken.');
      }

      return token;
    } on TimeoutException {
      throw FacebookAuthFailure('Facebook no respondio a tiempo.');
    } catch (error) {
      if (error is FacebookAuthFailure) rethrow;
      throw FacebookAuthFailure('No se pudo iniciar con Facebook: $error');
    }
  }
}
