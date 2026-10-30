import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

class WorkoutBackgroundService {
  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> initialize() async {
    if (!_supported) return;
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        autoStartOnBoot: false,
        isForegroundMode: true,
        notificationChannelId: 'workout_timer',
        initialNotificationTitle: 'STRIDE PRO',
        initialNotificationContent: 'Treino em andamento...',
        foregroundServiceNotificationId: 888,
        foregroundServiceTypes: [AndroidForegroundType.dataSync],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onStart,
        onBackground: (service) => true,
      ),
    );
  }

  @pragma('vm:entry-point')
  static void _onStart(ServiceInstance service) {
    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(
        title: 'STRIDE PRO',
        content: 'Treino em andamento...',
      );

      service.on('update').listen((data) {
        if (data == null) return;
        service.setForegroundNotificationInfo(
          title: 'STRIDE PRO - ${data['time'] ?? ''}',
          content: 'Total: ${data['total'] ?? ''}',
        );
      });

      service.on('stopService').listen((_) {
        service.stopSelf();
      });
    }
  }

  static Future<bool> start() {
    if (!_supported) return Future.value(false);
    return FlutterBackgroundService().startService();
  }

  static void updateNotification({
    required String time,
    required String totalTime,
  }) {
    if (!_supported) return;
    FlutterBackgroundService().invoke('update', {
      'time': time,
      'total': totalTime,
    });
  }

  static void stop() {
    if (!_supported) return;
    FlutterBackgroundService().invoke('stopService');
  }
}
