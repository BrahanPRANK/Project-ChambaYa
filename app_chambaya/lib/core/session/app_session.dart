class AppSession {
  AppSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final Map<String, dynamic> user;
  final String accessToken;
  final String refreshToken;

  String get userId => user['id'].toString();
  String get name => user['name']?.toString() ?? 'Usuario';

  Map<String, dynamic> toJson() => {
    'user': user,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };

  factory AppSession.fromJson(Map<String, dynamic> json) => AppSession(
    user: Map<String, dynamic>.from(json['user'] as Map),
    accessToken: json['accessToken'].toString(),
    refreshToken: json['refreshToken'].toString(),
  );
}
