import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class BrewNotificationService {
  BrewNotificationService() {
    _routeController = StreamController<String>.broadcast(
      onListen: () {
        final route = _pendingRoute;
        if (route == null) return;
        _pendingRoute = null;
        scheduleMicrotask(() => _routeController.add(route));
      },
    );
  }

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  late final StreamController<String> _routeController;
  String? _pendingRoute;
  var _initialized = false;

  Stream<String> get routes => _routeController.stream;

  Future<void> initialize() async {
    if (kIsWeb || _initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _emitRoute(payload);
        }
      },
    );
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.isNotEmpty) {
      _emitRoute(launchPayload);
    }
    _initialized = true;
  }

  Future<void> requestPermission() async {
    if (kIsWeb) return;
    await initialize();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      case TargetPlatform.iOS:
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      default:
        break;
    }
  }

  Future<void> scheduleCompletion({
    required String brewId,
    required Duration duration,
  }) async {
    if (kIsWeb) return;
    await initialize();
    await _plugin.zonedSchedule(
      id: _notificationId(brewId),
      title: '브루잉이 완료됐어요',
      body: '커피를 즐긴 뒤 맛 피드백을 남겨 주세요.',
      scheduledDate: tz.TZDateTime.from(
        DateTime.now().toUtc().add(duration),
        tz.UTC,
      ),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'brew_timer',
          '브루 타이머',
          channelDescription: '브루잉 완료 알림',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: '/brew/$brewId/feedback',
    );
  }

  Future<void> cancel(String brewId) async {
    if (kIsWeb || !_initialized) return;
    await _plugin.cancel(id: _notificationId(brewId));
  }

  int _notificationId(String value) {
    var hash = 0x811c9dc5;
    for (final codeUnit in value.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }

  void _emitRoute(String route) {
    if (_routeController.hasListener) {
      _routeController.add(route);
    } else {
      _pendingRoute = route;
    }
  }

  Future<void> dispose() => _routeController.close();
}
