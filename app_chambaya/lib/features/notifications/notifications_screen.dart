import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../shared/utils/formatters.dart';
import '../../shared/widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.api,
    required this.liveNotifications,
  });

  final ApiClient api;
  final List<Map<String, dynamic>> liveNotifications;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<dynamic>> notifications;

  @override
  void initState() {
    super.initState();
    notifications = loadNotifications();
  }

  Future<List<dynamic>> loadNotifications() async {
    final data = await widget.api.get('/notifications');
    final fromApi = dataList(
      data,
    ).map((item) => Map<String, dynamic>.from(item as Map)).toList();
    return [...widget.liveNotifications, ...fromApi];
  }

  Future<void> refresh() async {
    setState(() {
      notifications = loadNotifications();
    });
    await notifications;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: FutureBuilder<List<dynamic>>(
        future: notifications,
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
              icon: Icons.notifications_none,
              title: 'Sin notificaciones',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final notification = Map<String, dynamic>.from(
                items[index] as Map,
              );
              final type = notification['type']?.toString();
              final title =
                  notification['title']?.toString() ?? 'Notificaci\u00f3n';
              final body =
                  notification['body']?.toString() ??
                  notificationTypeText(type);
              return Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {},
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: const Color(0xFFF4F2EE),
                          child: Icon(
                            notificationIcon(type),
                            size: 18,
                            color: const Color(0xFF0A66C2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                body,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF666666),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatDate(notification['createdAt']?.toString()),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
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
