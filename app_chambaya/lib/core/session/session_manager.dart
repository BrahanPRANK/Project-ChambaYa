import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../network/api_client.dart';
import 'app_session.dart';

class SessionManager {
  SessionManager({required this.api});

  final ApiClient api;
  AppSession? _session;

  AppSession? get session => _session;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('session');
    if (raw == null) return;

    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _session = AppSession.fromJson(json);
      api.token = _session!.accessToken;
    } catch (_) {
      await clear();
    }
  }

  Future<void> save(AppSession session) async {
    _session = session;
    api.token = session.accessToken;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session', jsonEncode(session.toJson()));
  }

  Future<String?> refreshToken() async {
    final refresh = _session?.refreshToken;
    if (refresh == null || refresh.isEmpty) {
      await clear();
      return null;
    }

    try {
      final data = await api.post('/auth/refresh', {'refreshToken': refresh});
      final newAccess = data['accessToken'].toString();
      final newRefresh = data['refreshToken'].toString();
      final user = Map<String, dynamic>.from(data['user'] as Map);

      final updated = AppSession(
        user: user,
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      await save(updated);
      return newAccess;
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> clear() async {
    _session = null;
    api.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session');
  }
}
