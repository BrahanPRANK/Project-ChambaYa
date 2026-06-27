import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../../core/session/session_manager.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import '../messages/messages_screen.dart';
import '../reports/create_report_screen.dart';

class ProviderDetailScreen extends StatefulWidget {
  const ProviderDetailScreen({
    super.key,
    required this.api,
    required this.providerId,
    this.sessionManager,
    required this.realtime,
  });

  final ApiClient api;
  final String providerId;
  final SessionManager? sessionManager;
  final RealtimeService realtime;

  @override
  State<ProviderDetailScreen> createState() => _ProviderDetailScreenState();
}

class _ProviderDetailScreenState extends State<ProviderDetailScreen> {
  Map<String, dynamic>? _provider;
  bool _loading = true;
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
      final data = await widget.api.get(
        '/users/providers/${widget.providerId}',
      );
      _provider = Map<String, dynamic>.from(data['data'] as Map);
    } catch (e) {
      _error = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _startConversation() async {
    try {
      final response = await widget.api.post('/conversations/direct', {
        'userId': widget.providerId,
      });
      final conversation = Map<String, dynamic>.from(response['data'] as Map);
      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              api: widget.api,
              conversationId: conversation['id'].toString(),
              otherUserId: widget.providerId,
              otherUserName: _provider?['name']?.toString(),
              otherUserPhoto: _provider?['profilePicture']?.toString(),
              realtime: widget.realtime,
            ),
          ),
        );
      }
    } on TimeoutException {
      if (mounted) {
        showSnack(context, 'No se pudo conectar con el backend.');
      }
    } catch (e) {
      if (mounted) showSnack(context, e.toString());
    }
  }

  Future<void> _toggleLike(String postId) async {
    try {
      final response = await widget.api.post(
        '/provider-posts/$postId/like',
        {},
      );
      _replacePost(Map<String, dynamic>.from(response['data'] as Map));
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  void _replacePost(Map<String, dynamic> updatedPost) {
    final provider = _provider;
    if (provider == null) return;
    final posts = ((provider['providerPosts'] as List?) ?? [])
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
    final index = posts.indexWhere(
      (post) => post['id']?.toString() == updatedPost['id']?.toString(),
    );
    if (index == -1) return;
    posts[index] = updatedPost;
    if (mounted) {
      setState(() => _provider = {...provider, 'providerPosts': posts});
    }
  }

  Future<void> _comment(String postId) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: const Text('Comentar'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Enviar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value == null || value.trim().isEmpty) return;
    try {
      final response = await widget.api.post(
        '/provider-posts/$postId/comments',
        {'content': value.trim()},
      );
      _replacePost(Map<String, dynamic>.from(response['data'] as Map));
      if (mounted) showSnack(context, 'Comentario guardado.');
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  void _reportProviderPost(Map<String, dynamic> post) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: widget.api,
          targetType: 'PROVIDER_POST',
          targetId: post['id'].toString(),
          reportedUserId: post['providerId']?.toString() ?? widget.providerId,
        ),
      ),
    );
  }

  void _reportComment(Map<String, dynamic> comment) {
    final user = comment['user'] as Map?;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: widget.api,
          targetType: 'COMMENT',
          targetId: comment['id'].toString(),
          reportedUserId: user?['id']?.toString(),
        ),
      ),
    );
  }

  Future<void> _showCommentActions(Map<String, dynamic> comment) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      builder: (ctx) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.report_outlined, color: Color(0xFFC62828)),
          title: const Text('Reportar comentario'),
          onTap: () => Navigator.pop(ctx, 'report'),
        ),
      ),
    );
    if (action == 'report') _reportComment(comment);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F2EE),
      appBar: AppBar(
        title: const Text('Proveedor'),
        actions: [
          IconButton(
            tooltip: 'Reportar',
            onPressed: _provider == null
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CreateReportScreen(
                          api: widget.api,
                          targetType: 'USER',
                          targetId: widget.providerId,
                          reportedUserId: widget.providerId,
                        ),
                      ),
                    );
                  },
            icon: const Icon(Icons.report_outlined),
          ),
        ],
      ),
      body: _loading
          ? const LoadingList()
          : _error != null
          ? ErrorView(message: _error!, onRetry: _load)
          : _buildContent(theme, colorScheme),
    );
  }

  Widget _buildContent(ThemeData theme, ColorScheme colorScheme) {
    final p = _provider!;
    final profession =
        (p['mainProfession'] as Map?)?['name']?.toString() ?? 'Proveedor';
    final district = (p['district'] as Map?)?['name']?.toString() ?? 'Arequipa';
    final availability = p['availability']?.toString() == 'BUSY'
        ? 'Ocupado'
        : 'Disponible';
    final posts = (p['providerPosts'] as List?) ?? [];
    final reviews = (p['receivedReviews'] as List?) ?? [];

    return ListView(
      padding: const EdgeInsets.all(16),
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
                        backgroundImage: p['profilePicture'] == null
                            ? null
                            : NetworkImage(p['profilePicture'].toString()),
                        child: p['profilePicture'] == null
                            ? Text(
                                initials(p['name']?.toString() ?? 'P'),
                                style: const TextStyle(fontSize: 22),
                              )
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      p['name']?.toString() ?? 'Proveedor',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (p['isPremium'] == true) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified,
                      size: 18,
                      color: Color(0xFF1F7A5A),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '$profession - $district',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF666666),
                ),
              ),
              if (p['description'] != null &&
                  p['description'].toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    p['description'].toString(),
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
                      text: '${p['averageRating'] ?? 0}',
                    ),
                    InfoChip(
                      icon: Icons.reviews_outlined,
                      text: '${p['totalReviews'] ?? 0} rese\u00f1as',
                    ),
                    if (p['yearsExperience'] != null)
                      InfoChip(
                        icon: Icons.work_history_outlined,
                        text: '${p['yearsExperience']} a\u00f1os',
                      ),
                    InfoChip(
                      icon: p['availability']?.toString() == 'BUSY'
                          ? Icons.schedule_outlined
                          : Icons.check_circle_outline,
                      text: availability,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FilledButton.icon(
                  onPressed: _startConversation,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: const Text('Contactar'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),

        if (posts.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Trabajos realizados',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...posts.take(10).map((post) {
            final postMap = post as Map<String, dynamic>;
            final images = (postMap['images'] as List?) ?? [];
            final comments = (postMap['comments'] as List?) ?? [];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            postMap['description']?.toString() ??
                                'Sin descripci\u00f3n',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Opciones',
                          icon: const Icon(Icons.more_vert, size: 20),
                          onSelected: (value) {
                            if (value == 'report') {
                              _reportProviderPost(postMap);
                            }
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
                    if (images.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 72,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: images.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, i) {
                            final url = (images[i] as Map)['imageUrl']
                                ?.toString();
                            if (url == null) return const SizedBox.shrink();
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.network(
                                url,
                                width: 72,
                                height: 72,
                                fit: BoxFit.cover,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              _toggleLike(postMap['id'].toString()),
                          icon: const Icon(
                            Icons.thumb_up_alt_outlined,
                            size: 16,
                          ),
                          label: Text(
                            '${(postMap['_count'] as Map?)?['likes'] ?? 0}',
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => _comment(postMap['id'].toString()),
                          icon: const Icon(Icons.comment_outlined, size: 16),
                          label: Text(
                            '${(postMap['_count'] as Map?)?['comments'] ?? 0}',
                          ),
                        ),
                      ],
                    ),
                    if (comments.isNotEmpty) ...[
                      const Divider(height: 18),
                      const Text(
                        'Comentarios recientes',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF666666),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...comments.take(3).map((raw) {
                        final comment = Map<String, dynamic>.from(raw as Map);
                        final user = comment['user'] as Map?;
                        return GestureDetector(
                          onLongPress: () => _showCommentActions(comment),
                          child: Container(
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
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],

        if (reviews.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Rese\u00f1as',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          ...reviews.take(10).map((review) {
            final r = review as Map<String, dynamic>;
            final reviewer = (r['reviewer'] as Map?);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          child: Text(
                            initials(reviewer?['name']?.toString() ?? 'U'),
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            reviewer?['name']?.toString() ?? 'Usuario',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              Icons.star,
                              size: 14,
                              color: i < (r['rating'] as int? ?? 0)
                                  ? Colors.amber
                                  : Colors.grey.shade300,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (r['comment'] != null &&
                        r['comment'].toString().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        r['comment'].toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF666666),
                        ),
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
