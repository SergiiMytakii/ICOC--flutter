import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:icoc/presentation/bloc/insights/insights_event.dart';
import 'package:injectable/injectable.dart';
import 'package:logger/logger.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/notifications/notification_topic.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/core/notifications/notification_link.dart';
import 'package:icoc/core/routes/app_router.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/list_q&a/q&a_bloc.dart';
import 'package:icoc/presentation/bloc/video_bloc/video_bloc.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:icoc/core/user_languages.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

@Singleton()
class PushNotificationService {
  PushNotificationService(this._localCache);
  final log = Logger();
  final LocalCache _localCache;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  static const String _channelId = 'icoc_default_channel';
  static const String _silentChannelId = 'icoc_silent_channel';
  static const int _permissionReminderMaxDeclines = 2;
  static const Duration _permissionReminderInterval = Duration(days: 30);
  int _notificationIdCounter = 0;

  // Notification details constants
  static const NotificationDetails _silentNotificationDetails =
      NotificationDetails(
    android: AndroidNotificationDetails(
      _silentChannelId,
      'Silent Notifications',
      channelDescription: 'ICOC Silent Notifications',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      icon: '@mipmap/launcher_icon',
      showProgress: false,
      ongoing: false,
      autoCancel: true,
    ),
    iOS: DarwinNotificationDetails(
      presentSound: false,
      presentAlert: true,
      presentBadge: false,
    ),
  );

  static const NotificationDetails _soundNotificationDetails =
      NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      'Notifications',
      channelDescription: 'ICOC',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/launcher_icon',
    ),
    iOS: DarwinNotificationDetails(),
  );

  int _generateNotificationId() {
    return ++_notificationIdCounter;
  }

  static int _deterministicHash(String input) {
    int hash = 0;
    for (int i = 0; i < input.length; i++) {
      hash = 31 * hash + input.codeUnitAt(i);
    }
    return hash & 0x7FFFFFFF;
  }

  Future<void> initialize() async {
    tz.initializeTimeZones();
    await _initLocalNotifications();
    await _initFCM();
    // Topic subscriptions are handled after permission is granted in requestNotificationPermissionIfNeeded
  }

  @protected
  Future<void> subscribeTopicSafe(String topic) async {
    try {
      await FirebaseMessaging.instance.subscribeToTopic(topic);
    } catch (e, st) {
      log.w('FCM subscribe failed for $topic', error: e, stackTrace: st);
    }
  }

  @protected
  Future<bool> unsubscribeTopicSafe(String topic) async {
    try {
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      return true;
    } catch (e, st) {
      log.w('FCM unsubscribe failed for $topic', error: e, stackTrace: st);
      return false;
    }
  }

  Future<void> _initLocalNotifications() async {
    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/launcher_icon');
    const DarwinInitializationSettings iosInit = DarwinInitializationSettings();
    const InitializationSettings initSettings =
        InitializationSettings(android: androidInit, iOS: iosInit);
    await _local.initialize(initSettings,
        onDidReceiveNotificationResponse: (details) async {
      final payload = details.payload;
      if (payload != null && payload.isNotEmpty) {
        try {
          final data = json.decode(payload) as Map<String, dynamic>;
          openNotification(data);
          return;
        } catch (_) {}
      }
      getIt<NotificationsBloc>().add(const NotificationsListRequested());
      router.go('/$NOTIFICATIONS_SCREEN');
    });
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      'Notifications',
      description: 'ICOC',
      importance: Importance.high,
    );
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Create silent notification channel for local notifications
    const AndroidNotificationChannel silentChannel = AndroidNotificationChannel(
      _silentChannelId,
      'Silent Notifications',
      description: 'ICOC Silent Notifications',
      importance:
          Importance.low, // Low importance - won't show in notification bar
    );
    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(silentChannel);
  }

  Future<void> _initFCM() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      FirebaseMessaging.instance.onTokenRefresh.listen((t) async {
        try {
          await _localCache.saveString(StorageKeys.fcmToken, t);
          await _syncToken(t);
          unawaited(syncLanguageSubscriptions());
        } catch (e, st) {
          log.w('Token refresh handler failed', error: e, stackTrace: st);
        }
      });
    }
    FirebaseMessaging.onMessage.listen((message) async {
      await _showRemoteMessage(message);
      _refresh(NotificationLink.parse(message.data['link']));
    });
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleNavigation(message);
    });
    final initial = await messaging.getInitialMessage();
    if (initial != null) {
      _handleNavigation(initial);
    }
  }

  Future<void> requestNotificationPermissionIfNeeded() async {
    final asked =
        _localCache.getBool(StorageKeys.notificationsPermissionAsked) ?? false;
    try {
      if (asked) {
        // Permission already asked, check if we have token and re-subscribe if authorized
        final messaging = FirebaseMessaging.instance;
        final settings = await messaging.getNotificationSettings();
        if (settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional) {
          final existingToken = _localCache.getString(StorageKeys.fcmToken);
          if (existingToken == null || existingToken.isEmpty) {
            // No token stored, try to get one
            await _getTokenAndSubscribe(messaging);
          } else {
            unawaited(_retireQandaSubscriptions());
          }
        }
        return;
      }

      final messaging = FirebaseMessaging.instance;
      NotificationSettings settings = await messaging.getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.denied ||
          settings.authorizationStatus == AuthorizationStatus.notDetermined) {
        settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
      }

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        await _getTokenAndSubscribe(messaging);
      }
    } on Exception catch (_) {
      log.e('Failed to request notification permission',
          error: _, stackTrace: StackTrace.current);
    }
    await _localCache.saveBool(StorageKeys.notificationsPermissionAsked, true);
  }

  Future<bool> shouldShowPermissionReminderDialog() async {
    final bool asked =
        _localCache.getBool(StorageKeys.notificationsPermissionAsked) ?? false;
    if (!asked) {
      return false;
    }

    final int declines = await _getPermissionReminderDeclines();
    if (declines >= _permissionReminderMaxDeclines) {
      return false;
    }

    final DateTime now = DateTime.now().toUtc();
    final String? rawLastCheck = _localCache
        .getString(StorageKeys.notificationsPermissionReminderLastCheckAt);
    final DateTime? lastCheck =
        rawLastCheck == null ? null : DateTime.tryParse(rawLastCheck);

    if (lastCheck != null &&
        now.difference(lastCheck) < _permissionReminderInterval) {
      return false;
    }

    await _localCache.saveString(
      StorageKeys.notificationsPermissionReminderLastCheckAt,
      now.toIso8601String(),
    );

    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    final bool hasPermission =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;

    return !hasPermission;
  }

  Future<void> markPermissionReminderDeclined() async {
    final int currentDeclines = await _getPermissionReminderDeclines();
    await _localCache.saveDouble(
      StorageKeys.notificationsPermissionReminderDeclines,
      (currentDeclines + 1).toDouble(),
    );
  }

  Future<void> openNotificationSettings() async {
    final Uri uri = Uri.parse('app-settings:');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<int> _getPermissionReminderDeclines() async {
    final stored = _localCache
        .getDouble(StorageKeys.notificationsPermissionReminderDeclines);
    if (stored is double) {
      return stored.toInt();
    }
    if (stored is Future<double?>) {
      return (await stored)?.toInt() ?? 0;
    }
    return 0;
  }

  Future<void> _getTokenAndSubscribe(FirebaseMessaging messaging) async {
    bool canRequestToken = true;
    if (Platform.isIOS) {
      final apnsToken = await messaging.getAPNSToken();
      if (apnsToken == null) {
        log.w('iOS APNs token not available yet');
        canRequestToken = false;
      }
    }
    if (canRequestToken) {
      try {
        final token = await messaging.getToken();
        if (token == null) return;
        await _localCache.saveString(StorageKeys.fcmToken, token);
        await _syncToken(token);
        unawaited(syncLanguageSubscriptions());
      } catch (e, st) {
        if (_isGmsUnavailable(e)) {
          // Common on emulators/simulators without Play Services / APNs
          log.i('Skipping FCM token; messaging not available on this device.');
          return;
        }
        log.e('Failed to get FCM token', error: e, stackTrace: st);
      }
    }
  }

  bool _isGmsUnavailable(Object error) {
    final message = error.toString();
    return message.contains('SERVICE_NOT_AVAILABLE') ||
        message.contains('DEVELOPER_ERROR') ||
        message.contains('MISSING_INSTANCEID_SERVICE') ||
        message.contains('Unknown calling package name') ||
        message.contains('Play Services') ||
        message.contains('NOT_AVAILABLE');
  }

  Future<void> _showRemoteMessage(RemoteMessage message) async {
    final notification = message.notification;
    final android = message.notification?.android;
    if (notification != null) {
      await _local.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(_channelId, 'Notifications',
              channelDescription: 'ICOC',
              icon: android?.smallIcon ?? '@mipmap/launcher_icon',
              importance: Importance.high,
              priority: Priority.high),
          iOS: const DarwinNotificationDetails(),
        ),
        payload: json.encode({
          ...message.data,
          if (message.from?.contains('/topics/general') == true)
            'topic': 'general',
        }),
      );
    }
  }

  void _handleNavigation(RemoteMessage message) =>
      openNotification(message.data, from: message.from);

  void openNotification(Map<String, dynamic> data, {String? from}) {
    final link = NotificationLink.parse(data['link']);
    _refresh(link);
    final topic = data['topic'];
    final general = (topic is String && topic.startsWith('general')) ||
        (from?.contains('/topics/general') ?? false);
    final route = link.route;
    router.go(general || route == null || route.path == HOME
        ? '/$NOTIFICATIONS_SCREEN'
        : route.toString());
  }

  void _refresh(NotificationLink link) {
    getIt<NotificationsBloc>().add(const NotificationsListRequested());
    switch (link.route?.pathSegments.firstOrNull) {
      case SONGBOOK:
        getIt<SongsBloc>().add(const SongsEvent.songsRequested());
        break;
      case Q_AND_ANSVERS:
        getIt<QandABloc>().add(const QandAEvent.requested());
        break;
      case VIDEO:
        getIt<VideoBloc>().add(const VideoEvent.listRequested());
        break;
      case BIBLE_STUDY:
        getIt<BibleStudyBloc>().add(const BibleStudyEvent.listRequested());
        break;
      case INSIGHTS:
        getIt<InsightsBloc>()
            .add(const InsightsEvent.fetchAvailableLanguagesAndPosts());
        break;
      default:
        break;
    }
  }

  Future<void> showLocalNotification(
      {required String title, required String body}) async {
    await _local.show(
      _generateNotificationId(),
      title,
      body,
      _soundNotificationDetails,
    );
  }

  Future<void> showLocalNotificationWithSound(
      {required String title, required String body}) async {
    await _local.show(
      _generateNotificationId(),
      title,
      body,
      _soundNotificationDetails,
    );
  }

  Future<void> scheduleLocalNotification(
      {required String id,
      required DateTime scheduleAt,
      required String title,
      required String body}) async {
    await _local.zonedSchedule(
      _deterministicHash(id),
      title,
      body,
      tz.TZDateTime.from(scheduleAt, tz.local),
      _silentNotificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: id,
    );
  }

  Future<void> scheduleLocalNotificationWithSound(
      {required String id,
      required DateTime scheduleAt,
      required String title,
      required String body}) async {
    await _local.zonedSchedule(
      _deterministicHash(id),
      title,
      body,
      tz.TZDateTime.from(scheduleAt, tz.local),
      _soundNotificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: id,
    );
  }

  Future<void> cancelAll() async {
    await _local.cancelAll();
  }

  Future<void> _syncToken(String newToken) async {
    try {
      final String? lang = _localCache.getString(StorageKeys.locale);
      final String? oldToken = _localCache.getString(StorageKeys.fcmToken);

      // Generate a stable device ID using timestamp + random (persists in local storage)
      String? deviceId = _localCache.getString(StorageKeys.deviceId);
      if (deviceId == null || deviceId.isEmpty) {
        deviceId =
            '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch % 100000}';
        await _localCache.saveString(StorageKeys.deviceId, deviceId);
      }

      final collection = FirebaseFirestore.instance.collection('device_tokens');

      // Delete old token document if token changed (cleanup stale tokens)
      if (oldToken != null && oldToken.isNotEmpty && oldToken != newToken) {
        try {
          await collection.doc(oldToken).delete();
          log.i('Deleted old FCM token document');
        } catch (e) {
          log.w('Failed to delete old token document', error: e);
        }
      }

      // Store new token with device ID for multi-device tracking
      await collection.doc(newToken).set({
        'token': newToken,
        'deviceId': deviceId,
        'platform': Platform.isIOS ? 'ios' : 'android',
        'locale': lang,
        'updatedAt': FieldValue.serverTimestamp(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      log.i('FCM token synced to Firestore');
    } catch (e, st) {
      log.e('Failed to sync FCM token to Firestore', error: e, stackTrace: st);
    }
  }

  Future<void> updateLanguageSubscription(String newLocale) async {
    final String? prev = _localCache.getString(StorageKeys.locale);
    if (prev != null && prev.isNotEmpty && prev != newLocale) {
      await unsubscribeTopicSafe('general-lang-$prev');
    }
    await subscribeTopicSafe('general-lang-$newLocale');
    await _localCache.saveString(StorageKeys.locale, newLocale);
  }

  static final _languageSources = <String, Map<String, dynamic> Function()>{
    NotificationTopic.songbook.topic: () =>
        getIt<SongsUserLanguagesHandler>().languages,
    NotificationTopic.insights.topic: () =>
        getIt<InsightsUserLanguagesHandler>().languages,
    NotificationTopic.biblestudy.topic: () =>
        getIt<BibleStudyUserLanguagesHandler>().preferences,
    NotificationTopic.video.topic: () =>
        getIt<VideosUserLanguagesHandler>().preferences,
  };
  static final _defaultTopics = {
    ..._languageSources.keys,
    'general',
    'updates'
  };

  Map<String, dynamic> _languagesFor(String topic) {
    final selection = _languageSources[topic]?.call();
    if (selection != null && selection.isNotEmpty) return selection;
    final locale = _localCache.getString(StorageKeys.locale);
    return {if (locale != null && locale.isNotEmpty) locale: true};
  }

  // Old clients subscribed both to the base topic and to language topics.
  // Retry on a subsequent authorized startup if FCM rejected any removal.
  Future<void> _retireQandaSubscriptions() async {
    if (_localCache.getBool(StorageKeys.retiredQandaSubscriptions) == true)
      return;
    final codes = {
      ...languagesCodes.keys,
      ...?_localCache.getMap(StorageKeys.qAndALanguages)?.keys,
    };
    var complete = await unsubscribeTopicSafe(Q_AND_ANSVERS);
    for (final code in codes) {
      if (!await unsubscribeTopicSafe('$Q_AND_ANSVERS-lang-$code')) {
        complete = false;
      }
    }
    if (complete) {
      await _localCache.saveBool(StorageKeys.retiredQandaSubscriptions, true);
    }
  }

  Future<void> syncLanguageSubscriptions() async {
    final states = await getTopicStates();
    for (final topic in _defaultTopics) {
      if (states[topic] == true) {
        await syncTopicLangSubscriptionsFor(topic, _languagesFor(topic));
      }
    }
    await _retireQandaSubscriptions();
  }

  // A slow subscription from a previous selection must finish before the
  // next selection or a disable can take effect for the same topic.
  final _pending = <String, Future<void>>{};

  Future<void> _inOrder(String topic, Future<void> Function() action) {
    final previous = _pending[topic] ?? Future<void>.value();
    final work =
        previous.then((_) => action(), onError: (Object _) => action());
    _pending[topic] = work;
    return work.whenComplete(() {
      if (identical(_pending[topic], work)) _pending.remove(topic);
    });
  }

  Future<void> syncTopicLangSubscriptionsFor(
      String topic, Map<String, dynamic> activeLanguages) {
    final selection = Map.of(activeLanguages);
    return _inOrder(topic, () async {
      if ((await getTopicStates())[topic] != true) return;
      await _applyLanguages(topic, selection);
    });
  }

  Future<void> _applyLanguages(
      String topic, Map<String, dynamic> languages) async {
    for (final entry in languages.entries) {
      if (entry.value == false)
        await unsubscribeTopicSafe('$topic-lang-${entry.key}');
    }
    for (final entry in languages.entries) {
      if (entry.value == true)
        await subscribeTopicSafe('$topic-lang-${entry.key}');
    }
  }

  Future<Map<String, bool>> getTopicStates() async {
    final Map<String, dynamic>? saved =
        _localCache.getMap(StorageKeys.notificationTopics);
    if (saved == null || saved.isEmpty) {
      // Default: subscribe to all topics and persist
      final Map<String, bool> defaults = {
        for (final t in _defaultTopics) t: true,
      };
      await _localCache.saveMap(StorageKeys.notificationTopics, defaults);
      return defaults;
    }
    return {
      for (final topic in _defaultTopics)
        topic: saved[topic] == null || saved[topic] == true,
    };
  }

  Future<void> updateTopicSubscription({
    required String topic,
    required bool enabled,
  }) async {
    if (!_defaultTopics.contains(topic)) return;
    final current = await getTopicStates();
    current[topic] = enabled;
    await _localCache.saveMap(StorageKeys.notificationTopics, current);

    await _inOrder(topic, () async {
      if (enabled) {
        await subscribeTopicSafe(topic);
        await _applyLanguages(topic, _languagesFor(topic));
      } else {
        await unsubscribeTopicSafe(topic);
        for (final code in {
          ...languagesCodes.keys,
          ...?_languageSources[topic]?.call().keys
        }) {
          await unsubscribeTopicSafe('$topic-lang-$code');
        }
      }
    });
  }
}
