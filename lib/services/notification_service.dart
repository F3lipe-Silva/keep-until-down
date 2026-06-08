import 'dart:io' show Platform;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    if (!Platform.isAndroid) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings),
    );

    await _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(
      const AndroidNotificationChannel(
        'workout_timer',
        'Treino em Andamento',
        description: 'Notificação do cronômetro de treino',
        importance: Importance.low,
      ),
    );
  }

  static Future<void> showSundayAlert() async {
    if (!Platform.isAndroid) return;

    await _plugin.show(
      999,
      'STRIDE PRO',
      'Hoje é domingo! Revise sua rotina de treinos da semana.',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'sunday_alert',
          'Lembretes Semanais',
          channelDescription: 'Lembretes para planejar a semana',
          importance: Importance.high,
          priority: Priority.high,
          showWhen: true,
          enableVibration: true,
          playSound: true,
        ),
      ),
    );
  }
}
