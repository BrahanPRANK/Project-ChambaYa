import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../../core/session/app_session.dart';
import '../../core/session/session_manager.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import '../admin/admin_dashboard_screen.dart';
import '../jobs/job_detail_screen.dart';
import '../providers/create_provider_post_screen.dart';
import 'edit_profile_screen.dart';
import 'email_verification_sheet.dart';
import 'premium_verification_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.api,
    required this.session,
    required this.sessionManager,
    required this.realtime,
    required this.onLogout,
  });

  final ApiClient api;
  final AppSession session;
  final SessionManager sessionManager;
  final RealtimeService realtime;
  final VoidCallback onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with WidgetsBindingObserver {
  late Future<Map<String, dynamic>> me;
  bool pendingPremiumRefresh = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    me = loadMe();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && pendingPremiumRefresh) {
      pendingPremiumRefresh = false;
      syncPremiumAndRefresh();
    }
  }

  Future<Map<String, dynamic>> loadMe() async {
    final data = await widget.api.get('/users/me');
    final user = Map<String, dynamic>.from(data['data'] as Map);
    final workPosts = await widget.api.get('/work-posts/me/list');
    user['myWorkPosts'] = dataList(workPosts);
    if (user['mainProfessionId'] != null) {
      final verifications = await widget.api.get('/verifications/me');
      final list = dataList(verifications);
      user['latestVerification'] = list.isEmpty
          ? null
          : Map<String, dynamic>.from(list.first as Map);
    }
    if (user['mainProfessionId'] != null) {
      final providerPosts = await widget.api.get('/provider-posts/me/list');
      user['myProviderPosts'] = dataList(providerPosts);
    } else {
      user['myProviderPosts'] = [];
    }
    return user;
  }

  Future<void> refresh() async {
    setState(() {
      me = loadMe();
    });
    await me;
  }

  Future<void> syncPremiumAndRefresh() async {
    try {
      await widget.api.post('/premium/sync', {});
    } catch (_) {}
    await refresh();
  }

  Future<void> openEdit(Map<String, dynamic> user) async {
    final updated = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(api: widget.api, user: user),
      ),
    );

    if (updated != null) {
      setState(() {
        me = Future.value(updated);
      });
    }
  }

  Future<void> openVerification() async {
    final verified = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => EmailVerificationSheet(api: widget.api),
    );

    if (verified == true) await refresh();
  }

  Future<void> openCreateProviderPost() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreateProviderPostScreen(api: widget.api),
      ),
    );

    if (created == true) await refresh();
  }

  Future<void> openWorkPostDetail(Map<String, dynamic> post) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => JobDetailScreen(
          api: widget.api,
          jobId: post['id'].toString(),
          sessionManager: widget.sessionManager,
          realtime: widget.realtime,
        ),
      ),
    );
    await refresh();
  }

  Future<void> openProviderPostDetail(Map<String, dynamic> post) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _ProviderPostDetailScreen(post: post)),
    );
    await refresh();
  }

  void openAdminVerifications() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AdminDashboardScreen(api: widget.api)),
    );
  }

  Future<void> openPremiumDialog(Map<String, dynamic> user) async {
    final verification = user['latestVerification'] as Map?;
    final status = verification?['status']?.toString();
    if (status == 'PENDING') {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          title: const Text('Datos en revisión'),
          content: const Text(
            'Tus fotos ya fueron enviadas al administrador. Te avisaremos cuando tu perfil sea aprobado para continuar con Premium.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      await refresh();
      return;
    }

    if (status == 'APPROVED') {
      await buyPremium();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
        contentPadding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
        actionsPadding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
        title: const Text('Hazte Premium'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _PremiumPlanCard(),
            if (status == 'REJECTED') ...[
              const SizedBox(height: 12),
              const Text(
                'Tu solicitud anterior fue rechazada. Puedes enviar fotos nuevas para una nueva revisión.',
                style: TextStyle(color: Color(0xFFC62828)),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.verified),
            label: Text(
              status == 'REJECTED' ? 'Reenviar fotos' : 'Verificar datos',
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      final verified = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PremiumVerificationScreen(api: widget.api),
        ),
      );
      if (verified == true) await refresh();
    }
  }

  Future<void> buyPremium() async {
    try {
      final result = await widget.api.post('/premium/checkout', {});
      final url = result['data']?['checkoutUrl']?.toString();
      if (url != null && url.isNotEmpty) {
        pendingPremiumRefresh = true;
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        if (mounted) {
          showSnack(
            context,
            'Completa el pago en tu navegador y vuelve a la app.',
          );
        }
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      showSnack(context, e.message);
    }
  }

  Future<void> deleteWorkPost(String id) async {
    final confirmed = await _confirm(
      title: 'Eliminar publicaci\u00f3n',
      message:
          'Esta acci\u00f3n quitar\u00e1 el trabajo de la lista p\u00fablica.',
    );
    if (!confirmed) return;
    try {
      await widget.api.delete('/work-posts/$id');
      await refresh();
      if (mounted) showSnack(context, 'Publicaci\u00f3n eliminada.');
    } on ApiException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'No se pudo eliminar la publicaci\u00f3n.');
      }
    }
  }

  Future<void> editWorkPost(Map<String, dynamic> post) async {
    final title = TextEditingController(text: post['title']?.toString() ?? '');
    final description = TextEditingController(
      text: post['description']?.toString() ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Editar trabajo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              decoration: const InputDecoration(labelText: 'T\u00edtulo'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: description,
              decoration: const InputDecoration(labelText: 'Descripci\u00f3n'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (saved != true) return;
    try {
      await widget.api.patch('/work-posts/${post['id']}', {
        'title': title.text.trim(),
        'description': description.text.trim(),
      });
      await refresh();
      if (mounted) showSnack(context, 'Publicaci\u00f3n actualizada.');
    } on ApiException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'No se pudo actualizar la publicaci\u00f3n.');
      }
    } finally {
      title.dispose();
      description.dispose();
    }
  }

  Future<void> closeWorkPost(String id) async {
    final confirmed = await _confirm(
      title: 'Cerrar trabajo',
      message: 'El trabajo dejar\u00e1 de aparecer como activo.',
    );
    if (!confirmed) return;
    try {
      await widget.api.post('/work-posts/$id/close', {});
      await refresh();
      if (mounted) showSnack(context, 'Trabajo cerrado correctamente.');
    } on ApiException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) showSnack(context, 'No se pudo cerrar el trabajo.');
    }
  }

  Future<void> deleteProviderPost(String id) async {
    final confirmed = await _confirm(
      title: 'Eliminar trabajo realizado',
      message: 'Esta publicaci\u00f3n dejar\u00e1 de verse en tu perfil.',
    );
    if (!confirmed) return;
    try {
      await widget.api.delete('/provider-posts/$id');
      await refresh();
      if (mounted) showSnack(context, 'Publicaci\u00f3n eliminada.');
    } on ApiException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'No se pudo eliminar la publicaci\u00f3n.');
      }
    }
  }

  Future<void> editProviderPost(Map<String, dynamic> post) async {
    final description = TextEditingController(
      text: post['description']?.toString() ?? '',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Editar trabajo realizado'),
        content: TextField(
          controller: description,
          maxLines: 4,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (saved != true) return;
    try {
      await widget.api.patch('/provider-posts/${post['id']}', {
        'description': description.text.trim(),
      });
      await refresh();
      if (mounted) showSnack(context, 'Publicaci\u00f3n actualizada.');
    } on ApiException catch (error) {
      if (mounted) showSnack(context, error.message);
    } catch (_) {
      if (mounted) {
        showSnack(context, 'No se pudo actualizar la publicaci\u00f3n.');
      }
    } finally {
      description.dispose();
    }
  }

  Future<bool> _confirm({
    required String title,
    required String message,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FutureBuilder<Map<String, dynamic>>(
      future: me,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingList();
        }

        if (snapshot.hasError) {
          return ErrorView(
            message: snapshot.error.toString(),
            onRetry: refresh,
          );
        }

        final user = snapshot.data ?? widget.session.user;
        final profession =
            (user['mainProfession'] as Map?)?['name'] ?? 'Cliente';
        final district = (user['district'] as Map?)?['name'] ?? 'Arequipa';
        final photo = user['profilePicture']?.toString();
        final name = user['name']?.toString() ?? 'Usuario';
        final description = user['description']?.toString();
        final workPosts = (user['myWorkPosts'] as List?) ?? [];
        final providerPosts = (user['myProviderPosts'] as List?) ?? [];
        final latestVerification = user['latestVerification'] as Map?;
        final verificationStatus = latestVerification?['status']?.toString();

        return RefreshIndicator(
          onRefresh: refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            children: [
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                colorScheme.primary,
                                colorScheme.primary.withValues(alpha: .7),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: -34,
                          child: CircleAvatar(
                            radius: 38,
                            backgroundColor: Colors.white,
                            child: CircleAvatar(
                              radius: 34,
                              backgroundImage: photo != null
                                  ? NetworkImage(photo)
                                  : null,
                              child: photo == null
                                  ? Text(
                                      initials(name),
                                      style: const TextStyle(fontSize: 24),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),
                    Text(
                      name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (user['isPremium'] == true) ...[
                          const Icon(
                            Icons.verified,
                            size: 16,
                            color: Color(0xFF0A66C2),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '$profession \u00b7 $district',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                    if (description != null && description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          description,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF666666),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          InfoChip(
                            icon: Icons.star_outline,
                            text: '${user['averageRating'] ?? 0} rating',
                          ),
                          InfoChip(
                            icon: Icons.reviews_outlined,
                            text: '${user['totalReviews'] ?? 0} rese\u00f1as',
                          ),
                          if (user['isPremium'] == true)
                            const InfoChip(
                              icon: Icons.verified,
                              text: 'Premium',
                            ),
                          if (user['isEmailVerified'] == true)
                            const InfoChip(
                              icon: Icons.mark_email_read_outlined,
                              text: 'Correo verificado',
                            ),
                          InfoChip(
                            icon: user['availability']?.toString() == 'BUSY'
                                ? Icons.schedule_outlined
                                : Icons.check_circle_outline,
                            text: user['availability']?.toString() == 'BUSY'
                                ? 'Ocupado'
                                : 'Disponible',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (user['isEmailVerified'] != true) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: OutlinedButton.icon(
                          onPressed: openVerification,
                          icon: const Icon(
                            Icons.mark_email_unread_outlined,
                            size: 16,
                          ),
                          label: const Text('Verificar correo'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              if (user['mainProfessionId'] != null &&
                  user['isPremium'] != true) ...[
                const SizedBox(height: 10),
                if (verificationStatus != null) ...[
                  _VerificationStatusCard(status: verificationStatus),
                  const SizedBox(height: 10),
                ],
                FilledButton.icon(
                  onPressed: () => openPremiumDialog(user),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700),
                    foregroundColor: Colors.black,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  icon: const Icon(Icons.verified, size: 18),
                  label: Text(
                    verificationStatus == 'PENDING'
                        ? 'Datos en revisión'
                        : verificationStatus == 'APPROVED'
                        ? 'Continuar verificación'
                        : verificationStatus == 'REJECTED'
                        ? 'Reenviar verificación'
                        : 'Hazte Premium',
                  ),
                ),
              ],
              if (user['mainProfessionId'] != null) ...[
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: openCreateProviderPost,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 18,
                  ),
                  label: const Text('Publicar trabajo realizado'),
                ),
              ],
              if (user['adminProfile'] != null) ...[
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: openAdminVerifications,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  icon: const Icon(
                    Icons.admin_panel_settings_outlined,
                    size: 18,
                  ),
                  label: const Text('Panel admin'),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => openEdit(user),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Editar perfil'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: widget.onLogout,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  backgroundColor: const Color(0xFFF4F2EE),
                  foregroundColor: const Color(0xFFC62828),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Cerrar sesi\u00f3n'),
              ),
              if (workPosts.isNotEmpty) ...[
                const SizedBox(height: 20),
                const _SectionTitle('Mis trabajos publicados'),
                ...workPosts.map((item) {
                  final post = Map<String, dynamic>.from(item as Map);
                  return _WorkPostCard(
                    post: post,
                    onOpen: () => openWorkPostDetail(post),
                    onEdit: () => editWorkPost(post),
                    onClose: () => closeWorkPost(post['id'].toString()),
                    onDelete: () => deleteWorkPost(post['id'].toString()),
                  );
                }),
              ],
              if (providerPosts.isNotEmpty) ...[
                const SizedBox(height: 20),
                const _SectionTitle('Mis trabajos realizados'),
                ...providerPosts.map((item) {
                  final post = Map<String, dynamic>.from(item as Map);
                  return _ProviderPostCard(
                    post: post,
                    onOpen: () => openProviderPostDetail(post),
                    onEdit: () => editProviderPost(post),
                    onDelete: () => deleteProviderPost(post['id'].toString()),
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _VerificationStatusCard extends StatelessWidget {
  const _VerificationStatusCard({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isPending = status == 'PENDING';
    final isApproved = status == 'APPROVED';
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(
              isApproved
                  ? Icons.verified_user_outlined
                  : isPending
                  ? Icons.hourglass_top_outlined
                  : Icons.error_outline,
              color: isApproved
                  ? const Color(0xFF1F7A5A)
                  : isPending
                  ? const Color(0xFF0A66C2)
                  : const Color(0xFFC62828),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isApproved
                    ? 'Datos aprobados. Ya puedes continuar con el pago Premium.'
                    : isPending
                    ? 'Datos en revisión. El administrador revisará tus fotos.'
                    : 'Verificación rechazada. Puedes enviar fotos nuevas.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF555555)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PremiumPlanCard extends StatelessWidget {
  const _PremiumPlanCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE6F8FE), Color(0xFFFFFFFF)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFEAF6)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14A6D9).withValues(alpha: .10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFF14A6D9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Plan Premium',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3D6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Popular',
                            style: TextStyle(
                              color: Color(0xFF996A00),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    RichText(
                      text: TextSpan(
                        style: DefaultTextStyle.of(context).style,
                        children: [
                          TextSpan(
                            text: 'S/ 8.00',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: const Color(0xFF075E7D),
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          const TextSpan(
                            text: ' / mes',
                            style: TextStyle(
                              color: Color(0xFF60737A),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _BenefitRow(
            icon: Icons.visibility_outlined,
            color: Color(0xFF14A6D9),
            text: 'Aparece primero en los resultados',
          ),
          const SizedBox(height: 8),
          const _BenefitRow(
            icon: Icons.verified_outlined,
            color: Color(0xFFF2B84B),
            text: 'Distintivo de proveedor verificado',
          ),
          const SizedBox(height: 8),
          const _BenefitRow(
            icon: Icons.trending_up,
            color: Color(0xFF22A06B),
            text: 'Mas visibilidad para tus publicaciones',
          ),
          const SizedBox(height: 8),
          const _BenefitRow(
            icon: Icons.notifications_active_outlined,
            color: Color(0xFFE85D75),
            text: 'Recibe los mejores trabajos primero',
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF17313A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _WorkPostCard extends StatelessWidget {
  const _WorkPostCard({
    required this.post,
    required this.onOpen,
    required this.onEdit,
    required this.onClose,
    required this.onDelete,
  });

  final Map<String, dynamic> post;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onClose;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final images = (post['images'] as List?) ?? [];
    final budget = post['budget'] == null
        ? 'Precio a tratar'
        : 'S/ ${post['budget']}';
    final createdAt = post['createdAt']?.toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (images.isNotEmpty) _PostCoverImage(images: images),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post['title']?.toString() ?? 'Trabajo',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    post['description']?.toString() ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF666666),
                    ),
                  ),
                  if (createdAt != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Publicado ${formatDate(createdAt)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      InfoChip(icon: Icons.payments_outlined, text: budget),
                      InfoChip(
                        icon: Icons.people_outline,
                        text:
                            '${(post['_count'] as Map?)?['applications'] ?? 0} postulantes',
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Editar'),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onClose,
                          icon: const Icon(Icons.done_all, size: 16),
                          label: const Text('Cerrar'),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Eliminar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostCoverImage extends StatelessWidget {
  const _PostCoverImage({required this.images});

  final List<dynamic> images;

  @override
  Widget build(BuildContext context) {
    final first = images.first as Map;
    final url = first['imageUrl']?.toString();
    if (url == null) return const SizedBox.shrink();
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Container(
        color: const Color(0xFFF4F2EE),
        child: Image.network(
          url,
          width: double.infinity,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => Container(
            color: const Color(0xFFF4F2EE),
            alignment: Alignment.center,
            child: const Icon(
              Icons.image_not_supported_outlined,
              color: Color(0xFFCCCCCC),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderPostCard extends StatelessWidget {
  const _ProviderPostCard({
    required this.post,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> post;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final images = (post['images'] as List?) ?? [];
    final comments = (post['comments'] as List?) ?? [];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (images.isNotEmpty) _PostCoverImage(images: images),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post['description']?.toString() ?? 'Trabajo realizado',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      InfoChip(
                        icon: Icons.thumb_up_alt_outlined,
                        text: '${(post['_count'] as Map?)?['likes'] ?? 0}',
                      ),
                      InfoChip(
                        icon: Icons.comment_outlined,
                        text: '${(post['_count'] as Map?)?['comments'] ?? 0}',
                      ),
                    ],
                  ),
                  if (comments.isNotEmpty) ...[
                    const Divider(height: 20),
                    const Text(
                      'Comentarios',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF666666),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...comments.take(5).map((raw) {
                      final comment = Map<String, dynamic>.from(raw as Map);
                      final user = comment['user'] as Map?;
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F2EE),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              color: Color(0xFF333333),
                              fontSize: 13,
                            ),
                            children: [
                              TextSpan(
                                text:
                                    '${user?['name']?.toString() ?? 'Usuario'}: ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text: comment['content']?.toString() ?? '',
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onEdit,
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Editar'),
                        ),
                      ),
                      Expanded(
                        child: TextButton.icon(
                          onPressed: onDelete,
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: const Text('Eliminar'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderPostDetailScreen extends StatelessWidget {
  const _ProviderPostDetailScreen({required this.post});

  final Map<String, dynamic> post;

  @override
  Widget build(BuildContext context) {
    final images = (post['images'] as List?) ?? [];
    final comments = (post['comments'] as List?) ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF3F2EF),
      appBar: AppBar(title: const Text('Trabajo realizado')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (images.isNotEmpty) _PostCoverImage(images: images),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post['description']?.toString() ?? 'Trabajo realizado',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          InfoChip(
                            icon: Icons.thumb_up_alt_outlined,
                            text:
                                '${(post['_count'] as Map?)?['likes'] ?? 0} me gusta',
                          ),
                          InfoChip(
                            icon: Icons.comment_outlined,
                            text:
                                '${(post['_count'] as Map?)?['comments'] ?? 0} comentarios',
                          ),
                          if (post['createdAt'] != null)
                            InfoChip(
                              icon: Icons.schedule_outlined,
                              text: formatDate(post['createdAt']?.toString()),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Comentarios',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (comments.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Todavía no hay comentarios en esta publicación.',
                  style: TextStyle(color: Color(0xFF666666)),
                ),
              ),
            )
          else
            ...comments.map((raw) {
              final comment = Map<String, dynamic>.from(raw as Map);
              final user = comment['user'] as Map?;
              final name = user?['name']?.toString() ?? 'Usuario';
              final photo = user?['profilePicture']?.toString();
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: photo == null
                            ? null
                            : NetworkImage(photo),
                        child: photo == null
                            ? Text(
                                initials(name),
                                style: const TextStyle(fontSize: 11),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(comment['content']?.toString() ?? ''),
                            if (comment['createdAt'] != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                formatDate(comment['createdAt']?.toString()),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
