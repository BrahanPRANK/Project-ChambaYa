import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/realtime/realtime_service.dart';
import '../../core/session/session_manager.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';
import 'provider_detail_screen.dart';

class ProvidersScreen extends StatefulWidget {
  const ProvidersScreen({
    super.key,
    required this.api,
    required this.sessionManager,
    required this.realtime,
  });

  final ApiClient api;
  final SessionManager sessionManager;
  final RealtimeService realtime;

  @override
  State<ProvidersScreen> createState() => _ProvidersScreenState();
}

class _ProvidersScreenState extends State<ProvidersScreen> {
  final search = TextEditingController();
  Timer? _searchDebounce;
  late Future<List<dynamic>> providers;

  @override
  void initState() {
    super.initState();
    providers = loadProviders();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<List<dynamic>> loadProviders() async {
    final data = await widget.api.get('/users/providers', {
      'search': search.text.trim(),
    });
    return dataList(data);
  }

  void runSearch() {
    setState(() {
      providers = loadProviders();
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

  void openDetail(String providerId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProviderDetailScreen(
          api: widget.api,
          providerId: providerId,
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
                hintText: 'Buscar electricista, gasfitero...',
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
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: providers,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingList();
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: snapshot.error.toString(),
                  onRetry: runSearch,
                );
              }
              final items = snapshot.data ?? [];
              if (items.isEmpty) {
                return const EmptyView(
                  icon: Icons.groups_outlined,
                  title: 'Sin proveedores',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final provider = Map<String, dynamic>.from(
                    items[index] as Map,
                  );
                  return ProviderTile(
                    provider: provider,
                    onTap: () => openDetail(provider['id'].toString()),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class ProviderTile extends StatelessWidget {
  const ProviderTile({super.key, required this.provider, this.onTap});

  final Map<String, dynamic> provider;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profession =
        (provider['mainProfession'] as Map?)?['name'] ?? 'Proveedor';
    final district = (provider['district'] as Map?)?['name'] ?? 'Arequipa';
    final photo = provider['profilePicture']?.toString();
    final name = provider['name']?.toString() ?? 'Proveedor';

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: photo != null ? NetworkImage(photo) : null,
                child: photo == null
                    ? Text(
                        initials(name),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (provider['isPremium'] == true)
                          const Icon(
                            Icons.verified,
                            size: 16,
                            color: Color(0xFF1F7A5A),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 12,
                          color: Color(0xFF666666),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '$profession - $district',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF666666),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        InfoChip(
                          icon: Icons.star_outline,
                          text: '${provider['averageRating'] ?? 0}',
                        ),
                        InfoChip(
                          icon: provider['availability']?.toString() == 'BUSY'
                              ? Icons.schedule_outlined
                              : Icons.check_circle_outline,
                          text: provider['availability']?.toString() == 'BUSY'
                              ? 'Ocupado'
                              : 'Disponible',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: Color(0xFF999999),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
