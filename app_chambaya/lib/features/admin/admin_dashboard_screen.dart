import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int tab = 0;
  bool loading = true;
  Map<String, dynamic> stats = {};
  List<dynamic> verifications = [];
  List<dynamic> reports = [];
  List<dynamic> users = [];
  List<dynamic> workPosts = [];
  List<dynamic> providerPosts = [];
  List<dynamic> comments = [];

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    setState(() => loading = true);
    try {
      final results = await Future.wait([
        widget.api.get('/admin/stats'),
        widget.api.get('/verifications/admin/pending'),
        widget.api.get('/reports', {'limit': '30'}),
        widget.api.get('/admin/users', {'limit': '30'}),
        widget.api.get('/admin/work-posts', {'limit': '20'}),
        widget.api.get('/admin/provider-posts', {'limit': '20'}),
        widget.api.get('/admin/comments', {'limit': '20'}),
      ]);

      if (!mounted) return;
      setState(() {
        stats = Map<String, dynamic>.from(results[0]['data'] as Map);
        verifications = dataList(results[1]);
        reports = dataList(results[2]);
        users = dataList(results[3]);
        workPosts = dataList(results[4]);
        providerPosts = dataList(results[5]);
        comments = dataList(results[6]);
      });
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> reviewVerification(String id, String status) async {
    final noteController = TextEditingController();
    final approved = status == 'APPROVED';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          approved ? Icons.verified_user_outlined : Icons.gpp_bad_outlined,
          color: approved ? const Color(0xFF159A73) : const Color(0xFFE85D75),
        ),
        title: Text(approved ? 'Aprobar identidad' : 'Rechazar solicitud'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              approved
                  ? 'Confirma que el rostro, el DNI y los datos pertenecen a la misma persona.'
                  : 'Indica el motivo para que el usuario pueda corregir su solicitud.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: noteController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: approved ? 'Observacion opcional' : 'Motivo',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!approved && noteController.text.trim().isEmpty) {
                showSnack(dialogContext, 'Escribe el motivo del rechazo.');
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            child: Text(approved ? 'Confirmar aprobacion' : 'Rechazar'),
          ),
        ],
      ),
    );
    final note = noteController.text.trim();
    noteController.dispose();
    if (confirmed != true) return;

    try {
      await widget.api.patch('/verifications/admin/$id/review', {
        'status': status,
        if (note.isNotEmpty) 'note': note,
      });
      await refresh();
      if (mounted) {
        showSnack(
          context,
          status == 'APPROVED'
              ? 'Usuario verificado. Ya puede activar Premium.'
              : 'Solicitud rechazada.',
        );
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  Future<void> reviewReport(
    String id,
    String status, {
    bool suspendUser = false,
  }) async {
    try {
      await widget.api.patch('/reports/$id/review', {
        'status': status,
        'suspendUser': suspendUser,
      });
      await refresh();
      if (mounted) showSnack(context, 'Reporte actualizado.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  Future<void> setUserActive(String id, bool isActive) async {
    try {
      await widget.api.patch('/admin/users/$id/active', {'isActive': isActive});
      await refresh();
      if (mounted) {
        showSnack(
          context,
          isActive ? 'Usuario reactivado.' : 'Usuario suspendido.',
        );
      }
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  Future<void> moderate(String path, String status) async {
    try {
      await widget.api.patch(path, {'status': status});
      await refresh();
      if (mounted) showSnack(context, 'Moderacion aplicada.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      ('Resumen', Icons.insights_outlined),
      ('Verificaciones', Icons.verified_user_outlined),
      ('Reportes', Icons.report_outlined),
      ('Usuarios', Icons.group_outlined),
      ('Moderacion', Icons.shield_outlined),
    ];

    return Material(
      color: const Color(0xFFF3FBFD),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F7FC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings_outlined,
                        color: Color(0xFF087FA8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Centro de administracion',
                            style: TextStyle(
                              color: Color(0xFF17313A),
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Seguridad, usuarios y contenido',
                            style: TextStyle(
                              color: Color(0xFF60737A),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: loading ? null : refresh,
                      tooltip: 'Actualizar',
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(tabs.length, (index) {
                      final selected = tab == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          selected: selected,
                          showCheckmark: false,
                          avatar: Icon(
                            tabs[index].$2,
                            size: 17,
                            color: selected
                                ? Colors.white
                                : const Color(0xFF087FA8),
                          ),
                          label: Text(tabs[index].$1),
                          selectedColor: const Color(0xFF087FA8),
                          backgroundColor: const Color(0xFFF3FBFD),
                          side: const BorderSide(color: Color(0xFFD7EEF5)),
                          labelStyle: TextStyle(
                            color: selected
                                ? Colors.white
                                : const Color(0xFF29454F),
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) => setState(() => tab = index),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const LoadingList()
                : RefreshIndicator(
                    onRefresh: refresh,
                    child: switch (tab) {
                      0 => _SummaryTab(stats: stats),
                      1 => _VerificationsTab(
                        items: verifications,
                        onReview: reviewVerification,
                      ),
                      2 => _ReportsTab(items: reports, onReview: reviewReport),
                      3 => _UsersTab(items: users, onSetActive: setUserActive),
                      _ => _ModerationTab(
                        workPosts: workPosts,
                        providerPosts: providerPosts,
                        comments: comments,
                        onModerate: moderate,
                      ),
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTab extends StatelessWidget {
  const _SummaryTab({required this.stats});

  final Map<String, dynamic> stats;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        'Usuarios',
        stats['users'],
        Icons.group_outlined,
        const Color(0xFF087FA8),
      ),
      (
        'Proveedores',
        stats['providers'],
        Icons.engineering_outlined,
        const Color(0xFF2E7D32),
      ),
      (
        'Trabajos activos',
        stats['activeWorkPosts'],
        Icons.work_outline,
        const Color(0xFFEF6C00),
      ),
      (
        'Reportes',
        stats['pendingReports'],
        Icons.report_outlined,
        const Color(0xFFC62828),
      ),
      (
        'Verificaciones',
        stats['pendingVerifications'],
        Icons.verified_user_outlined,
        const Color(0xFF7B61A8),
      ),
      (
        'Suspendidos',
        stats['suspendedUsers'],
        Icons.block_outlined,
        const Color(0xFF455A64),
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Resumen ejecutivo',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Indicadores principales de operacion y confianza.',
          style: TextStyle(color: Color(0xFF60737A)),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: cards
              .map(
                (item) => _StatCard(
                  title: item.$1,
                  value: item.$2?.toString() ?? '0',
                  icon: item.$3,
                  color: item.$4,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 18),
        _AdminCard(
          title: 'Ingresos premium',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'S/ ${stats['premiumRevenue'] ?? 0}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text('${stats['premiumPayments'] ?? 0} pagos confirmados'),
              const SizedBox(height: 14),
              _Bar(
                label: 'Usuarios activos',
                value: (stats['activeUsers'] ?? 0) as int,
                max: (stats['users'] ?? 1) as int,
              ),
              _Bar(
                label: 'Tratos completados',
                value: (stats['completedDeals'] ?? 0) as int,
                max: ((stats['workPosts'] ?? 1) as int).clamp(1, 999999),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _AdminCard(
          title: 'Auditoria reciente',
          child: Column(
            children: [
              for (final raw in (stats['recentAuditLogs'] as List? ?? const []))
                _AuditRow(item: Map<String, dynamic>.from(raw as Map)),
              if ((stats['recentAuditLogs'] as List? ?? const []).isEmpty)
                const Text('Todavia no hay acciones administrativas.'),
            ],
          ),
        ),
      ],
    );
  }
}

class _VerificationsTab extends StatelessWidget {
  const _VerificationsTab({required this.items, required this.onReview});

  final List<dynamic> items;
  final Future<void> Function(String id, String status) onReview;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyView(
        icon: Icons.verified_user_outlined,
        title: 'Sin verificaciones pendientes',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = Map<String, dynamic>.from(items[index] as Map);
        final user = Map<String, dynamic>.from((item['user'] as Map?) ?? {});
        final smile =
            ((item['smileProbability'] as num?)?.toDouble() ?? 0) * 100;
        final documentNumber = item['documentNumber']?.toString() ?? '-';
        return _AdminCard(
          title: user['name']?.toString() ?? 'Usuario',
          subtitle:
              'Expediente ${item['id'].toString().substring(0, 8).toUpperCase()}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3FBFD),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFD7EEF5)),
                ),
                child: Column(
                  children: [
                    _CaseRow(
                      icon: Icons.email_outlined,
                      label: 'Correo',
                      value: user['email']?.toString() ?? '-',
                    ),
                    _CaseRow(
                      icon: Icons.badge_outlined,
                      label: 'DNI declarado',
                      value: documentNumber,
                    ),
                    _CaseRow(
                      icon: Icons.face_retouching_natural,
                      label: 'Prueba de presencia',
                      value: item['livenessPassed'] == true
                          ? 'Aprobada'
                          : 'No confirmada',
                      valueColor: item['livenessPassed'] == true
                          ? const Color(0xFF159A73)
                          : const Color(0xFFE85D75),
                    ),
                    _CaseRow(
                      icon: Icons.sentiment_satisfied_alt,
                      label: 'Sonrisa detectada',
                      value: '${smile.toStringAsFixed(0)}%',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Evidencias',
                style: TextStyle(
                  color: Color(0xFF17313A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              _PhotoGrid(
                urls: [
                  item['selfieUrl']?.toString(),
                  item['documentFrontUrl']?.toString(),
                  item['documentBackUrl']?.toString(),
                ],
                labels: const ['Rostro', 'DNI frente', 'DNI reverso'],
              ),
              if (item['note'] != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('Nota del usuario: ${item['note']}'),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        onReview(item['id'].toString(), 'REJECTED'),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Rechazar'),
                  ),
                  FilledButton.icon(
                    onPressed: () =>
                        onReview(item['id'].toString(), 'APPROVED'),
                    icon: const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('Aprobar identidad'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab({required this.items, required this.onReview});

  final List<dynamic> items;
  final Future<void> Function(String id, String status, {bool suspendUser})
  onReview;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const EmptyView(
        icon: Icons.report_outlined,
        title: 'Sin reportes',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = Map<String, dynamic>.from(items[index] as Map);
        final reporter = Map<String, dynamic>.from(
          (item['reporter'] as Map?) ?? {},
        );
        final reported = Map<String, dynamic>.from(
          (item['reportedUser'] as Map?) ?? {},
        );
        final evidence = (item['evidenceImages'] as List? ?? const [])
            .map(
              (image) => Map<String, dynamic>.from(
                image as Map,
              )['imageUrl']?.toString(),
            )
            .toList();

        return _AdminCard(
          title: _reasonLabel(item['reason']?.toString()),
          subtitle: 'Estado: ${item['status']}',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reporta: ${reporter['name'] ?? '-'}'),
              Text('Reportado: ${reported['name'] ?? 'No especificado'}'),
              const SizedBox(height: 8),
              Text(item['description']?.toString() ?? 'Sin detalle del caso.'),
              if (evidence.isNotEmpty) ...[
                const SizedBox(height: 10),
                _PhotoGrid(urls: evidence, labels: const []),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        onReview(item['id'].toString(), 'IN_REVIEW'),
                    child: const Text('En revision'),
                  ),
                  OutlinedButton(
                    onPressed: () =>
                        onReview(item['id'].toString(), 'DISMISSED'),
                    child: const Text('Descartar'),
                  ),
                  FilledButton.tonal(
                    onPressed: () =>
                        onReview(item['id'].toString(), 'ACTION_TAKEN'),
                    child: const Text('Resolver'),
                  ),
                  FilledButton(
                    onPressed: reported['id'] == null
                        ? null
                        : () => onReview(
                            item['id'].toString(),
                            'USER_SUSPENDED',
                            suspendUser: true,
                          ),
                    child: const Text('Suspender usuario'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UsersTab extends StatelessWidget {
  const _UsersTab({required this.items, required this.onSetActive});

  final List<dynamic> items;
  final Future<void> Function(String id, bool isActive) onSetActive;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final user = Map<String, dynamic>.from(items[index] as Map);
        final active = user['isActive'] == true;
        return _AdminCard(
          title: user['name']?.toString() ?? 'Usuario',
          subtitle: user['email']?.toString(),
          child: Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InfoChip(
                      icon: Icons.work_outline,
                      text:
                          user['mainProfession']?['name']?.toString() ??
                          'Sin oficio',
                    ),
                    InfoChip(
                      icon: Icons.location_on_outlined,
                      text: user['district']?['name']?.toString() ?? 'Arequipa',
                    ),
                    InfoChip(
                      icon: Icons.star_outline,
                      text:
                          '${user['averageRating'] ?? 0} (${user['totalReviews'] ?? 0})',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: active,
                onChanged: (value) => onSetActive(user['id'].toString(), value),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ModerationTab extends StatelessWidget {
  const _ModerationTab({
    required this.workPosts,
    required this.providerPosts,
    required this.comments,
    required this.onModerate,
  });

  final List<dynamic> workPosts;
  final List<dynamic> providerPosts;
  final List<dynamic> comments;
  final Future<void> Function(String path, String status) onModerate;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Trabajos publicados', style: _sectionStyle),
        const SizedBox(height: 8),
        for (final item in workPosts.map(_asMap))
          _ModerationItem(
            item: item,
            titleKey: 'title',
            bodyKey: 'description',
            statusPath: '/admin/work-posts/${item['id']}/status',
            activeStatus: 'ACTIVE',
            hiddenStatus: 'HIDDEN',
            onModerate: onModerate,
          ),
        const SizedBox(height: 16),
        const Text('Publicaciones de proveedores', style: _sectionStyle),
        const SizedBox(height: 8),
        for (final item in providerPosts.map(_asMap))
          _ModerationItem(
            item: item,
            titleKey: 'provider.name',
            bodyKey: 'description',
            statusPath: '/admin/provider-posts/${item['id']}/status',
            activeStatus: 'ACTIVE',
            hiddenStatus: 'HIDDEN',
            onModerate: onModerate,
          ),
        const SizedBox(height: 16),
        const Text('Comentarios', style: _sectionStyle),
        const SizedBox(height: 8),
        for (final item in comments.map(_asMap))
          _ModerationItem(
            item: item,
            titleKey: 'user.name',
            bodyKey: 'content',
            statusPath: '/admin/comments/${item['id']}/status',
            activeStatus: 'ACTIVE',
            hiddenStatus: 'HIDDEN',
            onModerate: onModerate,
          ),
      ],
    );
  }
}

class _ModerationItem extends StatelessWidget {
  const _ModerationItem({
    required this.item,
    required this.titleKey,
    required this.bodyKey,
    required this.statusPath,
    required this.activeStatus,
    required this.hiddenStatus,
    required this.onModerate,
  });

  final Map<String, dynamic> item;
  final String titleKey;
  final String bodyKey;
  final String statusPath;
  final String activeStatus;
  final String hiddenStatus;
  final Future<void> Function(String path, String status) onModerate;

  @override
  Widget build(BuildContext context) {
    final status = item['status']?.toString() ?? activeStatus;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _AdminCard(
        title: _valueForKey(item, titleKey) ?? 'Contenido',
        subtitle: 'Estado: $status',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_valueForKey(item, bodyKey) ?? ''),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => onModerate(statusPath, activeStatus),
                  child: const Text('Restaurar'),
                ),
                FilledButton.tonal(
                  onPressed: () => onModerate(statusPath, hiddenStatus),
                  child: const Text('Ocultar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CaseRow extends StatelessWidget {
  const _CaseRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF087FA8)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF60737A)),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: valueColor ?? const Color(0xFF17313A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.title, required this.child, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0xFFD7EEF5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: const TextStyle(color: Color(0xFF60737A))),
            ],
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 42) / 2,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFD7EEF5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            Text(title, style: const TextStyle(color: Color(0xFF60737A))),
          ],
        ),
      ),
    );
  }
}

class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({required this.urls, required this.labels});

  final List<String?> urls;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final clean = urls.where((url) => url != null && url.isNotEmpty).toList();
    if (clean.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(clean.length, (index) {
        return SizedBox(
          width: 120,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  clean[index]!,
                  height: 110,
                  width: 120,
                  fit: BoxFit.cover,
                ),
              ),
              if (index < labels.length)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    labels[index],
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.label, required this.value, required this.max});

  final String label;
  final int value;
  final int max;

  @override
  Widget build(BuildContext context) {
    final progress = max <= 0 ? 0.0 : (value / max).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: $value'),
          const SizedBox(height: 5),
          LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
          ),
        ],
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final actor = item['actor'] as Map?;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.history, size: 18, color: Color(0xFF666666)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${actor?['name'] ?? 'Sistema'} · ${item['action']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

String? _valueForKey(Map<String, dynamic> item, String key) {
  if (!key.contains('.')) return item[key]?.toString();
  dynamic current = item;
  for (final part in key.split('.')) {
    if (current is! Map) return null;
    current = current[part];
  }
  return current?.toString();
}

Map<String, dynamic> _asMap(dynamic value) {
  return Map<String, dynamic>.from(value as Map);
}

String _reasonLabel(String? reason) {
  return switch (reason) {
    'SCAM' => 'Posible estafa',
    'SPAM' => 'Spam',
    'OFFENSIVE_LANGUAGE' => 'Lenguaje ofensivo',
    'FAKE_PROFILE' => 'Perfil falso',
    'FAKE_JOB' => 'Trabajo falso',
    'NO_SHOW' => 'No se presento',
    'DAMAGE' => 'Danos o perjuicio',
    'HARASSMENT' => 'Acoso o amenaza',
    _ => 'Otro problema',
  };
}

const _sectionStyle = TextStyle(fontSize: 17, fontWeight: FontWeight.w800);
