// 휴대폰: flutter_local_notifications 로 정해진 때 알림, 안드로이드 SET_ALARM 으로 시계 앱 알람
import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final _p = FlutterLocalNotificationsPlugin();
bool _inited = false;

bool get canNotify => Platform.isAndroid || Platform.isIOS;

const _details = NotificationDetails(
  android: AndroidNotificationDetails('daykok', 'Reminders', channelDescription: 'Plans, special days and alarms', importance: Importance.high, priority: Priority.high),
  iOS: DarwinNotificationDetails(),
);

Future<void> initNotify() async {
  if (_inited) return;
  _inited = true;
  try {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    await _p.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
    ));
  } catch (_) {}
}

Future<bool> askNotePermission() async {
  await initNotify();
  try {
    final a = _p.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (a != null) return await a.requestNotificationsPermission() ?? true;
    final i = _p.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (i != null) return await i.requestPermissions(alert: true, sound: true) ?? false;
  } catch (_) {}
  return false;
}

/// 정해진 때 한 번
Future<void> scheduleNote(int id, DateTime when, String title, String body) async {
  await initNotify();
  if (!when.isAfter(DateTime.now())) return;
  try {
    await _p.zonedSchedule(id, title, body, tz.TZDateTime.from(when, tz.local), _details, androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
  } catch (_) {}
}

/// 되풀이: weekday(1=월 … 7=일)가 없으면 매일 그 시각, 있으면 매주 그 요일 그 시각
Future<void> scheduleRepeat(int id, int hour, int min, int? weekday, String title, String body) async {
  await initNotify();
  try {
    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, min);
    for (var i = 0; i < 8; i++) {
      if (at.isAfter(now) && (weekday == null || at.weekday == weekday)) break;
      at = at.add(const Duration(days: 1));
    }
    await _p.zonedSchedule(id, title, body, at, _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle, matchDateTimeComponents: weekday == null ? DateTimeComponents.time : DateTimeComponents.dayOfWeekAndTime);
  } catch (_) {}
}

Future<void> cancelAllNotes() async {
  await initNotify();
  try {
    await _p.cancelAll();
  } catch (_) {}
}

/// 휴대폰 기본 시계 앱에 알람 넣기. days: 1=일 2=월 … 7=토 (안드로이드 Calendar 값)
Future<bool> setPhoneAlarm(int hour, int minute, String label, List<int> days) async {
  if (!Platform.isAndroid) return false;
  try {
    final intent = AndroidIntent(
      action: 'android.intent.action.SET_ALARM',
      arguments: <String, dynamic>{
        'android.intent.extra.alarm.HOUR': hour,
        'android.intent.extra.alarm.MINUTES': minute,
        if (label.isNotEmpty) 'android.intent.extra.alarm.MESSAGE': label,
        if (days.isNotEmpty) 'android.intent.extra.alarm.DAYS': days,
        'android.intent.extra.alarm.SKIP_UI': false,
      },
    );
    await intent.launch();
    return true;
  } catch (_) {
    return false;
  }
}

/// 북마크: 브라우저에 새 탭으로 열기 (대표님 12-01). 크롬은 같은 앱이 연 탭을 다시 쓰려 해서,
/// 「새 탭」 표시 + 열 때마다 다른 앱 표시를 붙여 늘 새로 뜨게 한다.
Future<bool> openNewTab(String url) async {
  if (!Platform.isAndroid) return false;
  try {
    final intent = AndroidIntent(
      action: 'action_view',
      data: url,
      flags: const [0x10000000], // FLAG_ACTIVITY_NEW_TASK
      arguments: <String, dynamic>{
        'create_new_tab': true,
        'com.android.browser.application_id': 'moabiz${DateTime.now().millisecondsSinceEpoch}',
      },
    );
    await intent.launch();
    return true;
  } catch (_) {
    return false;
  }
}
