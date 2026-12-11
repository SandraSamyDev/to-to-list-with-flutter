import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class SmartRemindersService {
  SmartRemindersService._();
  static final SmartRemindersService instance = SmartRemindersService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings();

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(initSettings);

    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> showInstantReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    await init();

    const androidDetails = AndroidNotificationDetails(
      'smart_reminders_channel',
      'Smart Task Reminders',
      channelDescription: 'Smart reminders for tasks and focus sessions',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(id, title, body, details);
  }

  Future<int> triggerPendingTasksSmartReminder() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 0;

    final snap = await FirebaseFirestore.instance
        .collection('tasks')
        .where('userId', isEqualTo: uid)
        .get();

    final pendingTitles = <String>[];
    for (final doc in snap.docs) {
      final data = doc.data();
      if (data['isDone'] != true) {
        final title = data['title']?.toString().trim() ?? '';
        if (title.isNotEmpty) {
          pendingTitles.add(title);
        }
      }
    }

    if (pendingTitles.isEmpty) {
      await showInstantReminder(
        id: 101,
        title: 'All Caught Up! ✨',
        body: 'You completed all your tasks. Time to celebrate or relax 💖',
      );
      return 0;
    }

    final preview = pendingTitles.take(2).join(' • ');
    await showInstantReminder(
      id: 102,
      title: 'Smart Reminder: ${pendingTitles.length} Task(s) Left 🌸',
      body: 'Up next: $preview',
    );
    return pendingTitles.length;
  }
}
