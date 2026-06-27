import 'package:flutter/foundation.dart';

const localWifiIp = '192.168.0.100';
const localApiBaseUrl = 'http://$localWifiIp:4000/api';
const _apiFromBuild = String.fromEnvironment('API_BASE_URL');
const googleServerClientId = String.fromEnvironment(
  'GOOGLE_SERVER_CLIENT_ID',
  defaultValue:
      '75588190927-md20kasjij8cgss5c1i79v7u4lahefdl.apps.googleusercontent.com',
);

String get apiBaseUrl {
  if (_apiFromBuild.isNotEmpty) return _apiFromBuild;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return localApiBaseUrl;
  }
  return 'http://localhost:4000/api';
}
