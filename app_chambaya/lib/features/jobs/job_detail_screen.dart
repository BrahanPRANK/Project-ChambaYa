import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../../core/session/session_manager.dart';
import '../../models/work_post_model.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import '../messages/messages_screen.dart';
import '../reports/create_report_screen.dart';

class JobDetailScreen extends StatefulWidget {
  const JobDetailScreen({
    super.key,
    required this.api,
    required this.jobId,
    required this.sessionManager,
    required this.realtime,
  });

  final ApiClient api;
  final String jobId;
  final SessionManager sessionManager;
  final RealtimeService realtime;

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  WorkPostModel? _job;
  Map<String, dynamic>? _rawJob;
  bool _loading = true;
  bool _applying = false;
  bool _contacting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.get('/work-posts/${widget.jobId}');
      _rawJob = Map<String, dynamic>.from(data['data'] as Map);
      _job = WorkPostModel.fromJson(_rawJob!);
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _apply() async {
    setState(() => _applying = true);
    try {
      await widget.api.post('/applications/work-posts/${widget.jobId}', {});
      if (mounted) {
        showSnack(context, 'Postulaci\u00f3n enviada correctamente.');
        await _load();
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
    } on TimeoutException {
      if (mounted) {
        showSnack(context, 'No se pudo conectar con el backend.');
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _startConversation() async {
    setState(() => _contacting = true);
    try {
      final response = await widget.api.post('/conversations/direct', {
        'userId': _job!.clientId,
      });
      if (mounted) {
        final conversation = Map<String, dynamic>.from(response['data'] as Map);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              api: widget.api,
              conversationId: conversation['id'].toString(),
              otherUserId: _job!.clientId,
              otherUserName: _job?.clientName,
              otherUserPhoto: (_rawJob?['client'] as Map?)?['profilePicture']
                  ?.toString(),
              realtime: widget.realtime,
            ),
          ),
        );
      }
    } on TimeoutException {
      if (mounted) showSnack(context, 'No se pudo conectar.');
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    } finally {
      if (mounted) setState(() => _contacting = false);
    }
  }

  Future<void> _setApplicationStatus(
    String applicationId,
    String status,
  ) async {
    try {
      await widget.api.patch('/applications/$applicationId/status', {
        'status': status,
      });
      await _load();
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  Future<void> _chatWithProvider(Map provider) async {
    try {
      final response = await widget.api.post('/conversations/direct', {
        'userId': provider['id'].toString(),
      });
      final conversation = Map<String, dynamic>.from(response['data'] as Map);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            api: widget.api,
            conversationId: conversation['id'].toString(),
            otherUserId: provider['id']?.toString(),
            otherUserName: provider['name']?.toString(),
            otherUserPhoto: provider['profilePicture']?.toString(),
            realtime: widget.realtime,
          ),
        ),
      );
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  void _reportJob() {
    final raw = _rawJob;
    if (raw == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: widget.api,
          targetType: 'WORK_POST',
          targetId: widget.jobId,
          reportedUserId: raw['clientId']?.toString(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F2EE),
      appBar: AppBar(
        title: const Text('Detalle del trabajo'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opciones',
            onSelected: (value) {
              if (value == 'report') _reportJob();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.report_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Reportar publicacion'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const LoadingList()
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : _buildContent(theme),
    );
  }

  Widget _buildContent(ThemeData theme) {
    final job = _job!;
    final isOwner = widget.sessionManager.session?.userId == job.clientId;
    final clientPhoto = (_rawJob?['client'] as Map?)?['profilePicture']
        ?.toString();
    final clientName = job.clientName ?? 'Cliente';
    final applications = (_rawJob?['applications'] as List?) ?? [];
    final currentUserId = widget.sessionManager.session?.userId;
    final myApplication = applications
        .whereType<Map>()
        .cast<Map<dynamic, dynamic>?>()
        .firstWhere(
          (item) => item?['providerId']?.toString() == currentUserId,
          orElse: () => null,
        );
    final myApplicationStatus = myApplication?['status']?.toString();
    final alreadyApplied = myApplicationStatus != null;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        job.title,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    UrgencyChip(value: job.urgency),
                  ],
                ),
                const SizedBox(height: 12),
                Text(job.description, style: theme.textTheme.bodyLarge),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F2EE),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFE0DFD7)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.payments_outlined,
                        size: 18,
                        color: Color(0xFF0A66C2),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        job.budget == null
                            ? 'Presupuesto: precio a tratar'
                            : 'Presupuesto: S/ ${job.budget}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: const Color(0xFF0A66C2),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (job.districtName != null)
                      InfoChip(
                        icon: Icons.place_outlined,
                        text: job.districtName!,
                      ),
                    for (final p in job.professionNames)
                      InfoChip(icon: Icons.handyman_outlined, text: p),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundImage: clientPhoto != null
                          ? NetworkImage(clientPhoto)
                          : null,
                      child: clientPhoto == null
                          ? Text(
                              initials(clientName),
                              style: const TextStyle(fontSize: 12),
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            clientName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Publicado ${formatDate(job.createdAt.toIso8601String())}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (job.images.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: job.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(
                  job.images[i],
                  width: 100,
                  height: 100,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
        if (!isOwner) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _applying || alreadyApplied ? null : _apply,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            icon: _applying
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Icon(
                    alreadyApplied ? Icons.check_circle_outline : Icons.send,
                    size: 18,
                  ),
            label: Text(
              _applying
                  ? 'Postulando...'
                  : alreadyApplied
                  ? applicationStatusLabel(myApplicationStatus)
                  : 'Postular a este trabajo',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _contacting ? null : _startConversation,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
            icon: _contacting
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.chat_outlined, size: 18),
            label: const Text('Contactar al cliente'),
          ),
        ],
        if (isOwner) ...[
          const SizedBox(height: 20),
          Text(
            'Postulantes',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (applications.isEmpty)
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'A\u00fan no hay postulantes.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF666666),
                  ),
                ),
              ),
            )
          else
            ...applications.map((item) {
              final app = Map<String, dynamic>.from(item as Map);
              final provider = app['provider'] as Map?;
              final name = provider?['name']?.toString() ?? 'Proveedor';
              final photo = provider?['profilePicture']?.toString();
              final profession = (provider?['mainProfession'] as Map?)?['name']
                  ?.toString();
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundImage: photo != null
                              ? NetworkImage(photo)
                              : null,
                          child: photo == null ? Text(initials(name)) : null,
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          profession ?? 'Postulante',
                          style: const TextStyle(fontSize: 13),
                        ),
                        trailing: _StatusPill(
                          label: applicationStatusLabel(
                            app['status']?.toString(),
                          ),
                        ),
                        onTap: provider == null
                            ? null
                            : () => _chatWithProvider(provider),
                      ),
                      if (app['status']?.toString() == 'PENDING') ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _setApplicationStatus(
                                  app['id'].toString(),
                                  'REJECTED',
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFC62828),
                                  side: const BorderSide(
                                    color: Color(0xFFC62828),
                                  ),
                                ),
                                icon: const Icon(Icons.close, size: 16),
                                label: const Text('Rechazar'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _setApplicationStatus(
                                  app['id'].toString(),
                                  'ACCEPTED',
                                ),
                                icon: const Icon(Icons.check, size: 16),
                                label: const Text('Aceptar'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ],
    );
  }
}

String applicationStatusLabel(String? status) {
  return switch (status) {
    'PENDING' => 'Postulación enviada',
    'ACCEPTED' => 'Postulación aceptada',
    'REJECTED' => 'Postulación rechazada',
    'CANCELLED' => 'Postulación cancelada',
    _ => 'Postulación enviada',
  };
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F2EE),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFE0DFD7)),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, color: Color(0xFF666666)),
      ),
    );
  }
}
