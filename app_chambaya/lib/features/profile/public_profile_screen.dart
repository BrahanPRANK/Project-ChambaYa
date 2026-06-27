import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import '../reports/create_report_screen.dart';

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({
    super.key,
    required this.api,
    required this.userId,
  });

  final ApiClient api;
  final String userId;

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  Map<String, dynamic>? user;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final response = await widget.api.get('/users/${widget.userId}');
      user = Map<String, dynamic>.from(response['data'] as Map);
    } on TimeoutException {
      error = 'No se pudo conectar con el backend.';
    } catch (e) {
      error = e.toString();
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F2EE),
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            tooltip: 'Reportar',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CreateReportScreen(
                    api: widget.api,
                    targetType: 'USER',
                    targetId: widget.userId,
                    reportedUserId: widget.userId,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.report_outlined),
          ),
        ],
      ),
      body: loading
          ? const LoadingList()
          : error != null
          ? ErrorView(message: error!, onRetry: load)
          : _buildProfile(context, user!),
    );
  }

  Widget _buildProfile(BuildContext context, Map<String, dynamic> data) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final name = data['name']?.toString() ?? 'Usuario';
    final photo = data['profilePicture']?.toString();
    final profession =
        (data['mainProfession'] as Map?)?['name']?.toString() ?? 'Cliente';
    final district =
        (data['district'] as Map?)?['name']?.toString() ?? 'Arequipa';
    final providerPosts = (data['providerPosts'] as List?) ?? [];
    final workPosts = (data['workPosts'] as List?) ?? [];
    final reviews = (data['receivedReviews'] as List?) ?? [];
    final availability = data['availability']?.toString() == 'BUSY'
        ? 'Ocupado'
        : 'Disponible';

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
                    height: 96,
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
                        backgroundImage: photo == null
                            ? null
                            : NetworkImage(photo),
                        child: photo == null
                            ? Text(
                                initials(name),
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
                      name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (data['isPremium'] == true) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.verified,
                      size: 18,
                      color: Color(0xFF1F7A5A),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$profession - $district',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFF666666),
                ),
              ),
              if (data['description'] != null &&
                  data['description'].toString().isNotEmpty) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    data['description'].toString(),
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
                      text: '${data['averageRating'] ?? 0}',
                    ),
                    InfoChip(
                      icon: Icons.reviews_outlined,
                      text: '${data['totalReviews'] ?? 0} rese\u00f1as',
                    ),
                    InfoChip(
                      icon: data['availability']?.toString() == 'BUSY'
                          ? Icons.schedule_outlined
                          : Icons.check_circle_outline,
                      text: availability,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        if (providerPosts.isNotEmpty) ...[
          const SizedBox(height: 18),
          const _ProfileSectionTitle('Trabajos realizados'),
          ...providerPosts.map(
            (item) => _ProviderPublicationCard(
              api: widget.api,
              post: Map<String, dynamic>.from(item as Map),
              providerId: data['id']?.toString(),
            ),
          ),
        ],
        if (workPosts.isNotEmpty) ...[
          const SizedBox(height: 18),
          const _ProfileSectionTitle('Trabajos publicados'),
          ...workPosts.map(
            (item) => _WorkPublicationCard(
              api: widget.api,
              post: Map<String, dynamic>.from(item as Map),
              userId: data['id']?.toString(),
            ),
          ),
        ],
        if (reviews.isNotEmpty) ...[
          const SizedBox(height: 18),
          const _ProfileSectionTitle('Calificaciones'),
          ...reviews
              .take(10)
              .map(
                (item) =>
                    _ReviewCard(review: Map<String, dynamic>.from(item as Map)),
              ),
        ],
      ],
    );
  }
}

class _ProfileSectionTitle extends StatelessWidget {
  const _ProfileSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ProviderPublicationCard extends StatelessWidget {
  const _ProviderPublicationCard({
    required this.api,
    required this.post,
    required this.providerId,
  });

  final ApiClient api;
  final Map<String, dynamic> post;
  final String? providerId;

  void _report(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: api,
          targetType: 'PROVIDER_POST',
          targetId: post['id'].toString(),
          reportedUserId: post['providerId']?.toString() ?? providerId,
        ),
      ),
    );
  }

  void _reportComment(BuildContext context, Map<String, dynamic> comment) {
    final user = comment['user'] as Map?;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: api,
          targetType: 'COMMENT',
          targetId: comment['id'].toString(),
          reportedUserId: user?['id']?.toString(),
        ),
      ),
    );
  }

  Future<void> _showCommentActions(
    BuildContext context,
    Map<String, dynamic> comment,
  ) async {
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
    if (action == 'report' && context.mounted) {
      _reportComment(context, comment);
    }
  }

  @override
  Widget build(BuildContext context) {
    final images = (post['images'] as List?) ?? [];
    final comments = (post['comments'] as List?) ?? [];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty) _PublicationImage(images: images),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        post['description']?.toString() ?? 'Trabajo realizado',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Opciones',
                      icon: const Icon(Icons.more_vert, size: 20),
                      onSelected: (value) {
                        if (value == 'report') _report(context);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: Row(
                            children: [
                              Icon(Icons.report_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Reportar'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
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
                    'Comentarios recientes',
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
                    return GestureDetector(
                      onLongPress: () => _showCommentActions(context, comment),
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
        ],
      ),
    );
  }
}

class _WorkPublicationCard extends StatelessWidget {
  const _WorkPublicationCard({
    required this.api,
    required this.post,
    required this.userId,
  });

  final ApiClient api;
  final Map<String, dynamic> post;
  final String? userId;

  void _report(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: api,
          targetType: 'WORK_POST',
          targetId: post['id'].toString(),
          reportedUserId: post['clientId']?.toString() ?? userId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = (post['images'] as List?) ?? [];
    final district = (post['district'] as Map?)?['name']?.toString();
    final budget = post['budget'] == null
        ? 'Precio a tratar'
        : 'S/ ${post['budget']}';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty) _PublicationImage(images: images),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        post['title']?.toString() ?? 'Trabajo',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      tooltip: 'Opciones',
                      icon: const Icon(Icons.more_vert, size: 20),
                      onSelected: (value) {
                        if (value == 'report') _report(context);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'report',
                          child: Row(
                            children: [
                              Icon(Icons.report_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Reportar'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  post['description']?.toString() ?? '',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF666666),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    InfoChip(icon: Icons.payments_outlined, text: budget),
                    if (district != null)
                      InfoChip(icon: Icons.place_outlined, text: district),
                    InfoChip(
                      icon: Icons.people_outline,
                      text:
                          '${(post['_count'] as Map?)?['applications'] ?? 0} postulantes',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PublicationImage extends StatelessWidget {
  const _PublicationImage({required this.images});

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

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final reviewer = review['reviewer'] as Map?;
    final reviewerName = reviewer?['name']?.toString() ?? 'Usuario';
    final rating = int.tryParse(review['rating']?.toString() ?? '0') ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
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
                    initials(reviewerName),
                    style: const TextStyle(fontSize: 10),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reviewerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      Icons.star,
                      size: 14,
                      color: index < rating
                          ? Colors.amber
                          : Colors.grey.shade300,
                    ),
                  ),
                ),
              ],
            ),
            if (review['comment'] != null &&
                review['comment'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                review['comment'].toString(),
                style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
