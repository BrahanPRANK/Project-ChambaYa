import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'U';
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}

String formatDate(String? value) {
  if (value == null || value.isEmpty) return '';
  final date = DateTime.tryParse(value);
  if (date == null) return '';
  return DateFormat('HH:mm').format(date.toLocal());
}

IconData notificationIcon(String? type) {
  return switch (type) {
    'NEW_MESSAGE' => Icons.chat_bubble_outline,
    'NEW_JOB_POST' => Icons.work_outline,
    'NEW_APPLICATION' => Icons.assignment_ind_outlined,
    'DEAL_ACCEPTED' => Icons.handshake_outlined,
    'DEAL_FINISHED' => Icons.done_all,
    'NEW_REVIEW' => Icons.star_outline,
    'PREMIUM_ACTIVATED' => Icons.verified_outlined,
    'PREMIUM_EXPIRED' => Icons.timer_off_outlined,
    _ => Icons.notifications_none,
  };
}

String notificationTypeText(String? type) {
  return switch (type) {
    'NEW_MESSAGE' => 'Te llegó un mensaje.',
    'NEW_JOB_POST' => 'Salió un trabajo para tu oficio cerca de tu zona.',
    'NEW_APPLICATION' => 'Un proveedor postuló a tu trabajo.',
    'DEAL_ACCEPTED' => 'Un trato fue aceptado.',
    'DEAL_FINISHED' => 'Un trabajo fue finalizado.',
    'NEW_REVIEW' => 'Tienes una nueva reseña.',
    'PREMIUM_ACTIVATED' => 'Tu premium está activo.',
    'PREMIUM_EXPIRED' => 'Tu premium venció.',
    _ => 'Tienes una novedad en ChambaYa.',
  };
}

List<dynamic> dataList(Map<String, dynamic> response) {
  final value = response['data'];
  if (value is List) return value;
  return const [];
}

void showSnack(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
