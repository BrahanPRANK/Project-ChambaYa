import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;

class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );

    if (Platform.isAndroid) {
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  static Future<void> show({
    required String title,
    required String body,
    String? imageUrl,
  }) async {
    try {
      final style = imageUrl == null || imageUrl.isEmpty
          ? null
          : await _bigPictureStyle(imageUrl, title);

      final androidDetails = AndroidNotificationDetails(
        'chambaya_updates',
        'Avisos de ChambaYa',
        channelDescription: 'Mensajes, trabajos, tratos, reseñas y premium',
        importance: Importance.max,
        priority: Priority.high,
        styleInformation: style,
        category: AndroidNotificationCategory.status,
      );

      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        NotificationDetails(android: androidDetails),
      );
    } catch (error) {
      debugPrint('Error al mostrar notificación: $error');
    }
  }

  static Future<BigPictureStyleInformation?> _bigPictureStyle(
    String imageUrl,
    String title,
  ) async {
    final response = await http.get(Uri.parse(imageUrl));
    if (response.statusCode >= 400) return null;

    final tempDir = await getTemporaryDirectory();
    final file = File(
      '${tempDir.path}/chambaya_notification_${DateTime.now().millisecondsSinceEpoch}.jpg',
    );
    await file.writeAsBytes(response.bodyBytes);

    return BigPictureStyleInformation(
      FilePathAndroidBitmap(file.path),
      largeIcon: FilePathAndroidBitmap(file.path),
      contentTitle: title,
      htmlFormatContentTitle: true,
    );
  }
}
