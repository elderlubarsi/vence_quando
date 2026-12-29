import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class LocalNotifications {
  static final LocalNotifications _instance = LocalNotifications._internal();
  factory LocalNotifications() => _instance;
  LocalNotifications._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: darwin);
    await _plugin.initialize(settings, onDidReceiveNotificationResponse: _onTap);
  }

  void _onTap(NotificationResponse details) {}

  Future<void> scheduleForReminder(String reminderUuid, String title, DateTime dueDate, List<int> daysBefore) async {
    await cancelForReminder(reminderUuid);
    for (final d in daysBefore) {
      final notifyTime = dueDate.subtract(Duration(days: d));
      if (notifyTime.isBefore(DateTime.now()) && d != 0) continue;
      final id = _hashId(reminderUuid, d);
      await _plugin.zonedSchedule(
        id,
        'Vence Quando?',
        '$title vence em ${_fmtBr(dueDate)}',
        tz.TZDateTime.from(notifyTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails('reminders', 'Vencimentos', importance: Importance.high),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: d == 0 ? DateTimeComponents.time : null,
      );
    }
  }

  Future<void> cancelForReminder(String uuid) async {
    for (int d = 0; d <= 90; d++) {
      await _plugin.cancel(_hashId(uuid, d));
    }
  }

  int _hashId(String uuid, int d) {
    var h = 0;
    for (int i = 0; i < uuid.length; i++) h = (h * 31 + uuid.codeUnitAt(i)) % 100000;
    return ((h % 90000) + 10000) + d;
  }

  String _fmtBr(DateTime d) => '${d.day.toString().padLeft(2,'0')}/${d.month.toString().padLeft(2,'0')}/${d.year}';

  Future<void> requestPermissions() async {
    await _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
  }
}

final notificationsService = LocalNotifications();