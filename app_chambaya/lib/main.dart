import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/notifications/local_notification_service.dart';
import 'core/session/app_session.dart';
import 'core/session/session_manager.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationService.init();
  runApp(const ChambaYaApp());
}

class ChambaYaApp extends StatefulWidget {
  const ChambaYaApp({super.key});

  @override
  State<ChambaYaApp> createState() => _ChambaYaAppState();
}

class _ChambaYaAppState extends State<ChambaYaApp> {
  late final ApiClient api;
  late final SessionManager sessionManager;
  bool _loading = true;
  String? _startupError;

  @override
  void initState() {
    super.initState();
    api = ApiClient(apiBaseUrl);
    sessionManager = SessionManager(api: api);
    _init();
  }

  Future<void> _init() async {
    try {
      api.onRefreshToken = sessionManager.refreshToken;
      api.onUnauthenticated = _onUnauthenticated;
      await sessionManager.init().timeout(const Duration(seconds: 8));
      if (sessionManager.session != null) {
        await sessionManager.refreshToken().timeout(const Duration(seconds: 8));
      }
      if (mounted) setState(() => _loading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _startupError = error.toString();
        _loading = false;
      });
    }
  }

  void setSession(AppSession value) {
    sessionManager.save(value);
    setState(() {});
  }

  void _onUnauthenticated() {
    sessionManager.clear();
    if (mounted) setState(() {});
  }

  void logout() {
    sessionManager.clear();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF14A6D9);
    const appBg = Color(0xFFF3FBFD);
    const appText = Color(0xFF17313A);
    const appMuted = Color(0xFF60737A);
    const appBorder = Color(0xFFD7EEF5);
    const appError = Color(0xFFE85D75);

    final colors = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ChambaYa',
      theme: ThemeData(
        colorScheme: colors,
        useMaterial3: true,
        scaffoldBackgroundColor: appBg,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: ZoomPageTransitionsBuilder(
              allowEnterRouteSnapshotting: true,
            ),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: ZoomPageTransitionsBuilder(
              allowEnterRouteSnapshotting: true,
            ),
          },
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
          headlineMedium: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
          titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          titleSmall: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(fontSize: 15, height: 1.4),
          bodyMedium: TextStyle(fontSize: 13, height: 1.4),
          labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          labelSmall: TextStyle(fontSize: 11, color: Color(0xFF666666)),
        ),
        appBarTheme: AppBarTheme(
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 1,
          backgroundColor: Colors.white,
          foregroundColor: appText,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: appText,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: appBorder, width: 0.8),
          ),
          clipBehavior: Clip.antiAlias,
          margin: EdgeInsets.zero,
        ),
        navigationBarTheme: NavigationBarThemeData(
          elevation: 0,
          shadowColor: Colors.transparent,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: primaryColor.withValues(alpha: .14),
          labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              );
            }
            return const TextStyle(fontSize: 12, color: appMuted);
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(size: 22, color: primaryColor);
            }
            return const IconThemeData(size: 22, color: appMuted);
          }),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
            side: const BorderSide(color: primaryColor),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: appBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: appBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: primaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: const BorderSide(color: appError),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          labelStyle: const TextStyle(fontSize: 14, color: appMuted),
        ),
        dividerTheme: const DividerThemeData(
          thickness: 0.5,
          space: 1,
          color: appBorder,
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          labelStyle: const TextStyle(fontSize: 12),
          side: const BorderSide(color: appBorder),
          backgroundColor: Colors.white,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      home: _loading
          ? const _SplashScreen()
          : _startupError != null
          ? _StartupErrorScreen(
              apiBaseUrl: api.baseUrl,
              message: _startupError!,
              onRetry: () {
                setState(() {
                  _startupError = null;
                  _loading = true;
                });
                _init();
              },
            )
          : sessionManager.session == null
          ? AuthScreen(api: api, onAuthenticated: setSession)
          : MainShell(
              api: api,
              session: sessionManager.session!,
              sessionManager: sessionManager,
              onLogout: logout,
            ),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({
    required this.apiBaseUrl,
    required this.message,
    required this.onRetry,
  });

  final String apiBaseUrl;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off_outlined,
                  size: 48,
                  color: Color(0xFFC62828),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No se pudo iniciar la app',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'API: $apiBaseUrl\n\n$message',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF666666)),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset('assets/logo.png', width: 80, height: 80),
            ),
            const SizedBox(height: 16),
            const Text(
              'ChambaYa',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0A66C2),
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFF0A66C2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
