import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../../core/session/session_manager.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import '../reports/create_report_screen.dart';
import 'job_detail_screen.dart';

enum _JobFeedMode { recommended, all }

class JobsScreen extends StatefulWidget {
  const JobsScreen({
    super.key,
    required this.api,
    required this.sessionManager,
    required this.realtime,
  });

  final ApiClient api;
  final SessionManager sessionManager;
  final RealtimeService realtime;

  @override
  State<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends State<JobsScreen> {
  final search = TextEditingController();
  Timer? _searchDebounce;
  late Future<List<dynamic>> jobs;
  List<dynamic> districts = [];
  List<dynamic> professions = [];
  String? filterDistrictId;
  String? filterProfessionId;
  _JobFeedMode feedMode = _JobFeedMode.recommended;

  @override
  void initState() {
    super.initState();
    jobs = loadJobs();
    loadFilterOptions();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> loadFilterOptions() async {
    try {
      final d = await widget.api.get('/catalog/districts');
      final p = await widget.api.get('/catalog/professions');
      if (mounted) {
        setState(() {
          districts = dataList(d);
          professions = dataList(p);
        });
      }
    } catch (_) {}
  }

  Future<List<dynamic>> loadJobs() async {
    final query = <String, String?>{
      'search': search.text.trim(),
      'scope': feedMode == _JobFeedMode.all ? 'all' : 'recommended',
      if (filterDistrictId != null) 'districtId': filterDistrictId,
      if (filterProfessionId != null) 'professionId': filterProfessionId,
    };
    final data = await widget.api.get('/work-posts', query);
    return dataList(data);
  }

  Future<void> refresh() async {
    setState(() {
      jobs = loadJobs();
    });
    await jobs;
  }

  void runSearch() {
    setState(() {
      jobs = loadJobs();
    });
  }

  void queueSearch(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), runSearch);
  }

  void clearSearch() {
    search.clear();
    runSearch();
  }

  void openDetail(String jobId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobDetailScreen(
          api: widget.api,
          jobId: jobId,
          sessionManager: widget.sessionManager,
          realtime: widget.realtime,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: TextField(
              controller: search,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Buscar electricista, pintura...',
                hintStyle: const TextStyle(color: Color(0xFF999999)),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: Color(0xFF666666),
                ),
                suffixIcon: search.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Limpiar',
                        onPressed: clearSearch,
                        icon: const Icon(
                          Icons.close,
                          size: 18,
                          color: Color(0xFF666666),
                        ),
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF4F2EE),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(6),
                  borderSide: const BorderSide(color: Color(0xFF0A66C2)),
                ),
              ),
              onChanged: queueSearch,
              onSubmitted: (_) => runSearch(),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<_JobFeedMode>(
                segments: const [
                  ButtonSegment(
                    value: _JobFeedMode.recommended,
                    icon: Icon(Icons.handyman_outlined, size: 18),
                    label: Text('Para m\u00ed'),
                  ),
                  ButtonSegment(
                    value: _JobFeedMode.all,
                    icon: Icon(Icons.public_outlined, size: 18),
                    label: Text('Todas'),
                  ),
                ],
                selected: {feedMode},
                showSelectedIcon: false,
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  textStyle: WidgetStateProperty.all(
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                onSelectionChanged: (selection) {
                  final nextMode = selection.first;
                  if (nextMode == feedMode) return;
                  setState(() => feedMode = nextMode);
                  runSearch();
                },
              ),
            ),
          ),
        ),
        if (districts.isNotEmpty || professions.isNotEmpty)
          Container(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _FilterChip(
                      label: filterDistrictId == null
                          ? 'Distrito'
                          : districts
                                .firstWhere(
                                  (d) => d['id'].toString() == filterDistrictId,
                                )['name']
                                .toString(),
                      selected: filterDistrictId != null,
                      onTap: _showDistrictPicker,
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: filterProfessionId == null
                          ? 'Oficio'
                          : professions
                                .firstWhere(
                                  (p) =>
                                      p['id'].toString() == filterProfessionId,
                                )['name']
                                .toString(),
                      selected: filterProfessionId != null,
                      onTap: _showProfessionPicker,
                    ),
                    if (filterDistrictId != null || filterProfessionId != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _ClearFilterChip(
                          onTap: () {
                            setState(() {
                              filterDistrictId = null;
                              filterProfessionId = null;
                            });
                            runSearch();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: refresh,
            child: FutureBuilder<List<dynamic>>(
              future: jobs,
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
                final items = snapshot.data ?? [];
                if (items.isEmpty) {
                  return const EmptyView(
                    icon: Icons.work_outline,
                    title: 'A\u00fan no hay trabajos',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final job = Map<String, dynamic>.from(items[index] as Map);
                    return JobCard(
                      api: widget.api,
                      job: job,
                      onTap: () => openDetail(job['id'].toString()),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _showDistrictPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Filtrar por distrito',
            style: Theme.of(ctx).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final d in districts)
            ListTile(
              title: Text(d['name'].toString()),
              selected: d['id'].toString() == filterDistrictId,
              onTap: () {
                Navigator.pop(ctx);
                setState(() => filterDistrictId = d['id'].toString());
                runSearch();
              },
            ),
        ],
      ),
    );
  }

  void _showProfessionPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Filtrar por oficio',
            style: Theme.of(ctx).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final p in professions)
            ListTile(
              title: Text(p['name'].toString()),
              selected: p['id'].toString() == filterProfessionId,
              onTap: () {
                Navigator.pop(ctx);
                setState(() => filterProfessionId = p['id'].toString());
                runSearch();
              },
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0A66C2) : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected ? const Color(0xFF0A66C2) : const Color(0xFFE0DFD7),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: selected ? Colors.white : const Color(0xFF333333),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 4),
              const Icon(Icons.close, size: 14, color: Colors.white),
            ] else ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_drop_down,
                size: 16,
                color: Color(0xFF666666),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ClearFilterChip extends StatelessWidget {
  const _ClearFilterChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F5),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFE0DFD7)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.refresh, size: 13, color: Color(0xFFC62828)),
            SizedBox(width: 4),
            Text(
              'Limpiar',
              style: TextStyle(fontSize: 12, color: Color(0xFFC62828)),
            ),
          ],
        ),
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.api, required this.job, this.onTap});

  final ApiClient api;
  final Map<String, dynamic> job;
  final VoidCallback? onTap;

  void _report(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CreateReportScreen(
          api: api,
          targetType: 'WORK_POST',
          targetId: job['id'].toString(),
          reportedUserId: job['clientId']?.toString(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final client = job['client'] as Map?;
    final clientName = client?['name']?.toString() ?? 'Cliente';
    final clientPhoto = client?['profilePicture']?.toString();
    final district = (job['district'] as Map?)?['name'] ?? 'Arequipa';
    final professions = ((job['professions'] as List?) ?? [])
        .map((item) => ((item as Map)['profession'] as Map?)?['name'])
        .whereType<Object>()
        .map((item) => item.toString())
        .toList();
    final images = (job['images'] as List?) ?? [];
    final firstImage = images.isEmpty
        ? null
        : (images.first as Map?)?['imageUrl']?.toString();
    final budgetText = job['budget'] == null
        ? 'Precio a tratar'
        : 'S/ ${job['budget']}';
    final publishedAt = job['createdAt']?.toString();

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (firstImage != null)
              AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  color: const Color(0xFFF4F2EE),
                  child: Image.network(
                    firstImage,
                    width: double.infinity,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: Icon(
                        Icons.image_not_supported_outlined,
                        color: Color(0xFFCCCCCC),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: clientPhoto != null
                            ? NetworkImage(clientPhoto)
                            : null,
                        child: clientPhoto == null
                            ? Text(
                                initials(clientName),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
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
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Row(
                              children: [
                                const Icon(
                                  Icons.place_outlined,
                                  size: 12,
                                  color: Color(0xFF666666),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  district.toString(),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFF666666),
                                  ),
                                ),
                              ],
                            ),
                            if (publishedAt != null) ...[
                              const SizedBox(height: 1),
                              Text(
                                'Publicado ${formatDate(publishedAt)}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                      UrgencyChip(
                        value: job['urgency']?.toString() ?? 'MEDIUM',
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
                  Text(
                    job['title']?.toString() ?? 'Trabajo',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (job['description']?.toString().isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      job['description']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF666666),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        size: 14,
                        color: const Color(0xFF0A66C2),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        budgetText,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0A66C2),
                        ),
                      ),
                      const Spacer(),
                      for (final profession in professions.take(2))
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F2EE),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              profession,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF666666),
                              ),
                            ),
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
