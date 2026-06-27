import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';

class AdminVerificationsScreen extends StatefulWidget {
  const AdminVerificationsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<AdminVerificationsScreen> createState() =>
      _AdminVerificationsScreenState();
}

class _AdminVerificationsScreenState extends State<AdminVerificationsScreen> {
  late Future<List<dynamic>> requests;

  @override
  void initState() {
    super.initState();
    requests = load();
  }

  Future<List<dynamic>> load() async {
    final data = await widget.api.get('/verifications/admin/pending');
    return dataList(data);
  }

  Future<void> review(String id, String status) async {
    try {
      await widget.api.patch('/verifications/admin/$id/review', {
        'status': status,
      });
      setState(() {
        requests = load();
      });
    } catch (error) {
      if (mounted) showSnack(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verificaciones')),
      body: FutureBuilder<List<dynamic>>(
        future: requests,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingList();
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const EmptyView(
              icon: Icons.verified_user_outlined,
              title: 'Sin solicitudes pendientes',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = Map<String, dynamic>.from(items[index] as Map);
              final user = item['user'] as Map?;
              final name = user?['name']?.toString() ?? 'Usuario';
              final imageUrl = item['selfieUrl']?.toString();
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(name),
                        subtitle: Text(user?['email']?.toString() ?? ''),
                      ),
                      if (imageUrl != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            imageUrl,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () =>
                                review(item['id'].toString(), 'REJECTED'),
                            child: const Text('Rechazar'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                review(item['id'].toString(), 'APPROVED'),
                            child: const Text('Aprobar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
