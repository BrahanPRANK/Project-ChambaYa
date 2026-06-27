import 'package:socket_io_client/socket_io_client.dart' as io;

import '../network/api_client.dart';
import '../notifications/local_notification_service.dart';

class RealtimeService {
  RealtimeService({
    required this.api,
    required this.onNotification,
    this.currentUserId,
  });

  final ApiClient api;
  final void Function(Map<String, dynamic>) onNotification;
  final String? currentUserId;
  io.Socket? _socket;
  final Set<String> _joinedConversations = {};

  void Function(String conversationId, String userId)? onTypingStart;
  void Function(String conversationId, String userId)? onTypingStop;
  void Function(Map<String, dynamic> message)? onMessageNew;
  void Function(Map<String, dynamic> message)? onMessageChanged;

  void connect() {
    final token = api.token;
    if (token == null || _socket != null) return;

    final socketUrl = api.baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
    _socket = io.io(
      socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(20)
          .setReconnectionDelay(800)
          .setAuth({'token': token})
          .build(),
    );

    _socket!
      ..onConnect((_) {
        for (final id in _joinedConversations) {
          _socket?.emit('conversation:join', id);
        }
      })
      ..on('notification:new', (data) {
        if (data is Map) {
          final notification = Map<String, dynamic>.from(data);
          onNotification(notification);
          final type = notification['type']?.toString();
          LocalNotificationService.show(
            title: notification['title']?.toString() ?? 'ChambaYa',
            body:
                notification['body']?.toString() ??
                _fallbackNotificationBody(type),
          );
        }
      })
      ..on('message:new', (data) {
        if (data is Map) {
          final message = Map<String, dynamic>.from(data);
          onMessageNew?.call(message);
          if (message['senderId']?.toString() == currentUserId) return;
          onNotification({
            'type': 'NEW_MESSAGE',
            'title': 'Nuevo mensaje',
            'body': message['content'] ?? 'Tienes un mensaje nuevo',
            'createdAt': DateTime.now().toIso8601String(),
          });
          LocalNotificationService.show(
            title: 'Nuevo mensaje',
            body: message['content']?.toString() ?? 'Tienes un mensaje nuevo',
            imageUrl: message['imageUrl']?.toString(),
          );
        }
      })
      ..on('message:updated', (data) {
        if (data is Map) {
          onMessageChanged?.call(Map<String, dynamic>.from(data));
        }
      })
      ..on('message:deleted', (data) {
        if (data is Map) {
          onMessageChanged?.call(Map<String, dynamic>.from(data));
        }
      })
      ..on('typing:start', (data) {
        if (data is Map) {
          final payload = Map<String, dynamic>.from(data);
          final convId = payload['conversationId']?.toString();
          final userId = payload['userId']?.toString();
          if (convId != null && userId != null) {
            onTypingStart?.call(convId, userId);
          }
        }
      })
      ..on('typing:stop', (data) {
        if (data is Map) {
          final payload = Map<String, dynamic>.from(data);
          final convId = payload['conversationId']?.toString();
          final userId = payload['userId']?.toString();
          if (convId != null && userId != null) {
            onTypingStop?.call(convId, userId);
          }
        }
      })
      ..connect();
  }

  void joinConversation(String id) {
    _joinedConversations.add(id);
    _socket?.emit('conversation:join', id);
  }

  void leaveConversation(String id) {
    _joinedConversations.remove(id);
    _socket?.emit('conversation:leave', id);
  }

  void emitTypingStart(String conversationId) {
    _socket?.emit('typing:start', conversationId);
  }

  void emitTypingStop(String conversationId) {
    _socket?.emit('typing:stop', conversationId);
  }

  void dispose() {
    onTypingStart = null;
    onTypingStop = null;
    onMessageNew = null;
    onMessageChanged = null;
    _joinedConversations.clear();
    _socket?.dispose();
    _socket = null;
  }

  String _fallbackNotificationBody(String? type) {
    return switch (type) {
      'NEW_MESSAGE' => 'Te llegó un mensaje.',
      'NEW_JOB_POST' => 'Hay un trabajo nuevo para tu oficio.',
      'NEW_APPLICATION' => 'Un trabajador postuló a tu publicación.',
      'APPLICATION_ACCEPTED' => 'Aceptaron tu postulación.',
      'DEAL_ACCEPTED' => 'Un trato fue aceptado.',
      'DEAL_FINISHED' => 'Un trabajo fue marcado como finalizado.',
      'NEW_REVIEW' => 'Tienes una nueva reseña.',
      'PREMIUM_ACTIVATED' => 'Tu premium está activo.',
      _ => 'Tienes una novedad en ChambaYa.',
    };
  }
}
