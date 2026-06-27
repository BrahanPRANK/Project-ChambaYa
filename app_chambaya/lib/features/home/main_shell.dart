import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/notifications/local_notification_service.dart';
import '../../core/realtime/realtime_service.dart';
import '../../core/session/app_session.dart';
import '../../core/session/session_manager.dart';
import '../../shared/utils/formatters.dart';
import '../admin/admin_dashboard_screen.dart';
import '../jobs/create_job_screen.dart';
import '../jobs/jobs_screen.dart';
import '../messages/messages_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';
import '../providers/providers_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.api,
    required this.session,
    required this.sessionManager,
    required this.onLogout,
  });

  final ApiClient api;
  final AppSession session;
  final SessionManager sessionManager;
  final VoidCallback onLogout;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int index = 0;
  bool adminMode = false;
  int _refreshCounter = 0;
  late final RealtimeService realtime;
  final List<Map<String, dynamic>> liveNotifications = [];
  late final AnimationController _fabController;
  late final Animation<double> _fabScale;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _fabScale = CurvedAnimation(
      parent: _fabController,
      curve: Curves.easeOutBack,
    );
    _fabController.forward();
    realtime = RealtimeService(
      api: widget.api,
      currentUserId: widget.session.userId,
      onNotification: (notification) {
        setState(() => liveNotifications.insert(0, notification));
        showSnack(
          context,
          notification['title']?.toString() ?? 'Nueva notificaci\u00f3n',
        );
      },
    )..connect();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showProfileHintOnce());
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (index == 0) {
      _fabController.forward();
    }
  }

  Future<void> _showProfileHintOnce() async {
    final needsProfile =
        widget.session.user['mainProfessionId'] == null ||
        widget.session.user['districtId'] == null;
    if (!needsProfile) return;

    final prefs = await SharedPreferences.getInstance();
    final key = 'profile_hint_${widget.session.userId}';
    if (prefs.getBool(key) == true) return;
    await prefs.setBool(key, true);

    await LocalNotificationService.show(
      title: 'Completa tu perfil',
      body:
          'Ve a Perfil y agrega tu distrito, descripci\u00f3n y oficio principal.',
    );

    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Completa tu perfil'),
        content: const Text(
          'Para aparecer como proveedor, recibir trabajos y usar mejor ChambaYa, entra a Perfil y completa tus datos. El oficio principal es el campo clave.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Luego'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => index = 4);
            },
            child: const Text('Ir a perfil'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _fabController.dispose();
    realtime.dispose();
    super.dispose();
  }

  Future<void> _createJob() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CreateJobScreen(api: widget.api)),
    );
    if (created == true && mounted) {
      setState(() {
        index = 0;
        _refreshCounter++;
      });
    }
  }

  List<Widget> _buildScreens() {
    return [
      JobsScreen(
        key: ValueKey('jobs-$_refreshCounter'),
        api: widget.api,
        sessionManager: widget.sessionManager,
        realtime: realtime,
      ),
      ProvidersScreen(
        api: widget.api,
        sessionManager: widget.sessionManager,
        realtime: realtime,
      ),
      MessagesScreen(api: widget.api, realtime: realtime),
      NotificationsScreen(
        api: widget.api,
        liveNotifications: liveNotifications,
      ),
      ProfileScreen(
        api: widget.api,
        session: widget.session,
        sessionManager: widget.sessionManager,
        realtime: realtime,
        onLogout: widget.onLogout,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final screens = _buildScreens();
    final isAdmin = widget.session.user['adminProfile'] != null;

    const primaryColor = Color(0xFF14A6D9);
    const surfaceTint = Color(0xFFE9F8FC);
    const borderColor = Color(0xFFD7EEF5);

    return Scaffold(
      backgroundColor: const Color(0xFFF3FBFD),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        shape: const Border(bottom: BorderSide(color: borderColor, width: 0.8)),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/logo.png',
                width: 26,
                height: 26,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'ChambaYa',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
          ],
        ),
        actions: [
          if (isAdmin)
            TextButton.icon(
              onPressed: () => setState(() => adminMode = !adminMode),
              icon: Icon(
                adminMode
                    ? Icons.person_outline
                    : Icons.admin_panel_settings_outlined,
                size: 18,
              ),
              label: Text(adminMode ? 'Vista usuario' : 'Admin'),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Stack(
              children: [
                IconButton(
                  tooltip: 'Notificaciones',
                  onPressed: () => setState(() => index = 3),
                  icon: const Icon(Icons.notifications_outlined, size: 22),
                ),
                if (liveNotifications.isNotEmpty)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE85D75),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        reverseDuration: const Duration(milliseconds: 180),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1).animate(animation),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 0.025),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
          );
        },
        child: KeyedSubtree(
          key: ValueKey(adminMode ? 'admin' : index),
          child: adminMode
              ? AdminDashboardScreen(api: widget.api)
              : screens[index],
        ),
      ),
      floatingActionButton: !adminMode && index == 0
          ? ScaleTransition(
              scale: _fabScale,
              child: FloatingActionButton.extended(
                onPressed: _createJob,
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Publicar',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            )
          : null,
      bottomNavigationBar: adminMode
          ? null
          : Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: borderColor, width: 0.7)),
              ),
              child: SizedBox(
                height: 64,
                child: NavigationBar(
                  backgroundColor: Colors.white,
                  indicatorColor: surfaceTint,
                  selectedIndex: index,
                  onDestinationSelected: (value) {
                    setState(() => index = value);
                    if (value == 0) _fabController.forward();
                  },
                  height: 64,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.work_outline),
                      selectedIcon: Icon(Icons.work),
                      label: 'Trabajos',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.groups_outlined),
                      selectedIcon: Icon(Icons.groups),
                      label: 'Proveedores',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.chat_bubble_outline),
                      selectedIcon: Icon(Icons.chat_bubble),
                      label: 'Mensajes',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.notifications_outlined),
                      selectedIcon: Icon(Icons.notifications),
                      label: 'Avisos',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: 'Perfil',
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
