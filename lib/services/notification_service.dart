import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/models.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String _channelId = 'fakerni_reminders';
  static const String _channelName = 'تذكيرات ومواعيد فكرني';
  static const String _channelDesc = 'تنبيهات المواعيد وطلبات الصيانة ومتابعة العملاء مع الصور المرفقة';

  Future<void> init({void Function(String? payload)? onTap}) async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        if (onTap != null) onTap(response.payload);
      },
    );

    await requestPermissions();
    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      await android.requestNotificationsPermission();
      try {
        await android.requestExactAlarmsPermission();
      } catch (_) {}
    }
  }

  NotificationDetails _buildDetails({String? bigPicturePath, String? bigText}) {
    StyleInformation? styleInfo;
    if (bigPicturePath != null && bigPicturePath.isNotEmpty && File(bigPicturePath).existsSync()) {
      styleInfo = BigPictureStyleInformation(
        FilePathAndroidBitmap(bigPicturePath),
        summaryText: bigText,
        contentTitle: null,
      );
    } else if (bigText != null && bigText.isNotEmpty) {
      styleInfo = BigTextStyleInformation(bigText);
    }

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      styleInformation: styleInfo,
    );
    return NotificationDetails(android: androidDetails);
  }

  Future<void> scheduleReminder(ReminderItem item, {String? imagePath}) async {
    await init();
    await cancelReminder(item.notificationId);
    if (item.isCompleted) return;

    final fireTime = item.remindAt.subtract(Duration(minutes: item.leadMinutes));
    final now = DateTime.now();

    // If lead time passed but actual appointment is still in the future, notify in 5 seconds or at remindAt.
    DateTime target = fireTime;
    if (target.isBefore(now)) {
      if (item.remindAt.isAfter(now)) {
        target = item.remindAt;
      } else {
        return; // Already in the past
      }
    }

    final tzTarget = tz.TZDateTime.from(target, tz.local);
    final bodyParts = <String>[];
    if (item.linkedName.isNotEmpty) bodyParts.add(item.linkedName);
    if (item.description.isNotEmpty) bodyParts.add(item.description);
    final body = bodyParts.isEmpty ? ReminderItem.categoryLabel(item.category) : bodyParts.join(' — ');

    try {
      await _plugin.zonedSchedule(
        id: item.notificationId,
        title: 'فكرني: ${item.title}',
        body: body,
        scheduledDate: tzTarget,
        notificationDetails: _buildDetails(bigPicturePath: imagePath, bigText: body),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: item.id,
      );
    } catch (_) {
      // Fallback to inexact alarm if exact alarm permission is denied on newer Android versions
      await _plugin.zonedSchedule(
        id: item.notificationId,
        title: 'فكرني: ${item.title}',
        body: body,
        scheduledDate: tzTarget,
        notificationDetails: _buildDetails(bigPicturePath: imagePath, bigText: body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: item.id,
      );
    }
  }

  Future<void> cancelReminder(int notificationId) async {
    try {
      await _plugin.cancel(id: notificationId);
    } catch (_) {}
  }

  Future<void> showTestNotification() async {
    await init();
    await _plugin.show(
      id: 999999,
      title: 'تجربة إشعار فكرني',
      body: 'التذكيرات تعمل بنجاح! سيصلك تنبيه لكل موعد مع بيانات العميل والصور المرفقة.',
      notificationDetails: _buildDetails(
        bigText: 'التذكيرات تعمل بنجاح! سيصلك تنبيه لكل موعد مع بيانات العميل والسكرين شوت المرفقة.',
      ),
    );
  }
}
