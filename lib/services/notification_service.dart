import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> initNotifications() async {
    // 1. Minta izin notifikasi (Android 13+ & iOS)
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      debugPrint('Izin notifikasi diberikan.');
    } else {
      debugPrint('Izin notifikasi ditolak.');
    }

    // Meminta izin platform spesifik untuk Android local notifications (POST_NOTIFICATIONS / exact alarm)
    final androidPlugin = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
    }

    // 2. Inisialisasi local notifications
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Notifikasi diklik: ${response.payload}');
      },
    );

    // Buat Notification Channel untuk Android
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'perbaikidiri_channel',
      'Pengingat Kurasi PerbaikiDiri',
      description: 'Channel untuk notifikasi dan pengingat kurasi harian',
      importance: Importance.high,
    );

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // 3. Ambil FCM Token
    String? token = await _firebaseMessaging.getToken();
    debugPrint('FCM Token: $token');

    // 4. Subscribe topik
    await _firebaseMessaging.subscribeToTopic('saluran_perbaikidiri');

    // 5. Foreground FCM listener
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Menerima pesan foreground: ${message.notification?.title}');
      if (message.notification != null) {
        showNotification(
          id: message.hashCode,
          title: message.notification!.title ?? 'PerbaikiDiri',
          body: message.notification!.body ?? 'Ada informasi baru untuk Anda!',
        );
      }
    });

    tz.initializeTimeZones();
  }

  Future<void> showNotification({required int id, required String title, required String body}) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'perbaikidiri_channel',
      'Pengingat Kurasi PerbaikiDiri',
      channelDescription: 'Channel untuk notifikasi dan pengingat kurasi harian',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
      payload: 'item_x',
    );
  }

  Future<void> scheduleIn15Minutes(String message) async {
    final now = tz.TZDateTime.now(tz.local);
    final scheduledDate = now.add(const Duration(minutes: 15));

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        999,
        '⏰ Pengingat Baca 15 Menit',
        message,
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'perbaikidiri_channel',
            'Pengingat Kurasi PerbaikiDiri',
            channelDescription: 'Channel untuk notifikasi dan pengingat kurasi harian',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      debugPrint('Pengingat 15 menit berhasil dijadwalkan.');
    } catch (e) {
      debugPrint('Gagal menjadwalkan pengingat 15 menit: $e');
    }
  }

  Future<void> scheduleReminderAtTime(TimeOfDay time, String message) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        888,
        '⏰ Jadwal Kurasi PerbaikiDiri',
        message,
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'perbaikidiri_channel',
            'Pengingat Kurasi PerbaikiDiri',
            channelDescription: 'Channel untuk notifikasi dan pengingat kurasi harian',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      debugPrint('Pengingat jadwal berhasil diset pukul ${time.hour}:${time.minute}');
    } catch (e) {
      debugPrint('Gagal menjadwalkan reminder custom time: $e');
    }
  }

  Future<void> scheduleDailyNotification({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'perbaikidiri_channel',
            'Pengingat Kurasi PerbaikiDiri',
            channelDescription: 'Channel untuk notifikasi dan pengingat kurasi harian',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      debugPrint('Pengingat harian berhasil dijadwalkan pukul $hour:$minute');
    } catch (e) {
      debugPrint('Gagal menjadwalkan notifikasi: $e');
    }
  }
}
