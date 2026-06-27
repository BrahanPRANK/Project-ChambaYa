import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ApiClient {
  ApiClient(this.baseUrl);

  final String baseUrl;
  String? token;

  /// Called when a 401 is received and token refresh is available.
  /// Should return the new access token or null if refresh failed.
  Future<String?> Function()? onRefreshToken;

  /// Called when token refresh fails (session is invalid).
  void Function()? onUnauthenticated;
  Future<String?>? _refreshInFlight;

  Uri uri(String path, [Map<String, String?> query = const {}]) {
    final cleanQuery = {
      for (final entry in query.entries)
        if (entry.value != null && entry.value!.isNotEmpty)
          entry.key: entry.value!,
    };

    return Uri.parse(
      '$baseUrl$path',
    ).replace(queryParameters: cleanQuery.isEmpty ? null : cleanQuery);
  }

  Map<String, String> get headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<Map<String, dynamic>> get(
    String path, [
    Map<String, String?> query = const {},
  ]) async {
    return _retryOnUnauthorized(path, () async {
      _logRequest('GET', path);
      final response = await http
          .get(uri(path, query), headers: headers)
          .timeout(const Duration(seconds: 12));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _retryOnUnauthorized(path, () async {
      _logRequest('POST', path);
      final response = await http
          .post(uri(path), headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 12));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    return _retryOnUnauthorized(path, () async {
      _logRequest('PATCH', path);
      final response = await http
          .patch(uri(path), headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 12));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> delete(String path) async {
    return _retryOnUnauthorized(path, () async {
      _logRequest('DELETE', path);
      final response = await http
          .delete(uri(path), headers: headers)
          .timeout(const Duration(seconds: 12));
      return _decode(response);
    });
  }

  Future<Map<String, dynamic>> uploadBytes({
    required String path,
    required String fieldName,
    required List<int> bytes,
    required String filename,
  }) async {
    return _retryOnUnauthorized(path, () async {
      _logRequest('UPLOAD', path);
      final request = http.MultipartRequest('POST', uri(path));
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      final contentType = _imageContentType(filename);
      request.files.add(
        http.MultipartFile.fromBytes(
          fieldName,
          bytes,
          filename: filename,
          contentType: contentType,
        ),
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 30),
      );
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    });
  }

  void _logRequest(String method, String path) {
    // Keep this during local development to diagnose device/network issues.
    // ignore: avoid_print
    print('[api] $method ${uri(path)}');
  }

  MediaType _imageContentType(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  Future<Map<String, dynamic>> _retryOnUnauthorized(
    String path,
    Future<Map<String, dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on ApiException catch (e) {
      if (e.statusCode == 401 &&
          onRefreshToken != null &&
          _canRefreshForPath(path)) {
        _refreshInFlight ??= onRefreshToken!().whenComplete(() {
          _refreshInFlight = null;
        });
        final newToken = await _refreshInFlight;
        if (newToken != null) {
          token = newToken;
          return await request();
        }
        onUnauthenticated?.call();
      }
      rethrow;
    }
  }

  bool _canRefreshForPath(String path) {
    const publicAuthPaths = {
      '/auth/refresh',
      '/auth/register',
      '/auth/login',
      '/auth/google',
      '/auth/facebook',
      '/auth/forgot-password',
      '/auth/reset-password',
      '/auth/verify-email',
    };

    return !publicAuthPaths.contains(path);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final text = response.body.trim();
    Map<String, dynamic> data = <String, dynamic>{};

    if (text.isNotEmpty) {
      try {
        final decoded = jsonDecode(text);
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        } else {
          data = {'data': decoded};
        }
      } catch (_) {
        data = {'message': text};
      }
    }

    if (response.statusCode >= 400) {
      throw ApiException(
        data['message']?.toString() ?? 'Error ${response.statusCode}',
        response.statusCode,
      );
    }

    return data;
  }
}

class ApiException implements Exception {
  ApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}
