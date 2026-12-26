import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/injection.dart';

class _MemoryCache implements LocalCache {
  final Map<String, dynamic> _store = <String, dynamic>{};

  @override
  bool? getBool(String key) => _store[key] as bool?;

  @override
  double? getDouble(String key) => _store[key] as double?;

  @override
  List<String>? getList(String key) => _store[key] as List<String>?;

  @override
  Map<String, dynamic>? getMap(String key) =>
      _store[key] as Map<String, dynamic>?;

  @override
  String? getString(String key) => _store[key] as String?;

  @override
  Future<void> removeValue(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> saveBool(String key, bool value) async {
    _store[key] = value;
  }

  @override
  Future<void> saveDouble(String key, double value) async {
    _store[key] = value;
  }

  @override
  Future<void> saveList(String key, List<String> value) async {
    _store[key] = value;
  }

  @override
  Future<void> saveMap(String key, Map<String, dynamic> value) async {
    _store[key] = Map<String, dynamic>.from(value);
  }

  @override
  Future<void> saveString(String key, String value) async {
    _store[key] = value;
  }
}

class _RecordingPushNotificationService extends PushNotificationService {
  _RecordingPushNotificationService(super.localCache);

  final List<String> subscribedTopics = <String>[];
  final List<String> unsubscribedTopics = <String>[];

  @override
  Future<void> subscribeTopicSafe(String topic) async {
    subscribedTopics.add(topic);
  }

  @override
  Future<bool> unsubscribeTopicSafe(String topic) async {
    unsubscribedTopics.add(topic);
    return topic != failUnsubscribe;
  }

  String? failUnsubscribe;
}

void main() {
  late _MemoryCache cache;
  late _RecordingPushNotificationService service;

  setUp(() async {
    cache = _MemoryCache();
    service = _RecordingPushNotificationService(cache);

    await cache.saveString(StorageKeys.locale, 'uk');
    await cache.saveMap(StorageKeys.notificationTopics, <String, dynamic>{
      'video': false,
    });
    await cache.saveMap(StorageKeys.videosAllLanguages, <String, dynamic>{
      'uk': true,
      'en': false,
    });

    await getIt.reset();
    getIt.registerSingleton<VideosUserLanguagesHandler>(
      VideosUserLanguagesHandler(cache),
    );
  });

  tearDown(() async {
    await getIt.reset();
  });

  test('old Q&A topics are retired while the content filter survives',
      () async {
    await cache.saveMap(StorageKeys.notificationTopics, {
      'qanda': true,
      'songbook': false,
      'biblestudy': false,
      'insights': false,
      'video': false,
    });
    await cache.saveMap(StorageKeys.qAndALanguages, {'ru': true, 'sk': false});
    getIt.registerSingleton(QandAUserLanguagesHandler(cache));
    await service.syncLanguageSubscriptions();
    expect(
        service.unsubscribedTopics,
        containsAll(
            ['qanda', 'qanda-lang-uk', 'qanda-lang-ru', 'qanda-lang-sk']));
    expect(
        service.subscribedTopics.where((t) => t.startsWith('qanda')), isEmpty);
    expect(service.subscribedTopics, contains('general-lang-uk'));
    expect((await service.getTopicStates()).containsKey('qanda'), isFalse);
    expect(QandAUserLanguagesHandler(cache).getActiveLanguages(), {'ru'});
    service.unsubscribedTopics.clear();
    await service.syncLanguageSubscriptions();
    expect(service.unsubscribedTopics, isEmpty);
  });

  test('a failed Q&A removal is retried and cannot be re-enabled', () async {
    await cache.saveMap(StorageKeys.notificationTopics, {
      'songbook': false,
      'biblestudy': false,
      'insights': false,
      'video': false,
    });
    service.failUnsubscribe = 'qanda-lang-en';
    await service.syncLanguageSubscriptions();
    service.unsubscribedTopics.clear();
    service.failUnsubscribe = null;
    await service.syncLanguageSubscriptions();
    expect(service.unsubscribedTopics, contains('qanda-lang-en'));
    await service.updateTopicSubscription(topic: 'qanda', enabled: true);
    expect(
        service.subscribedTopics.where((t) => t.startsWith('qanda')), isEmpty);
  });

  test('re-enabling video after a partial catalog uses saved languages',
      () async {
    final handler = getIt<VideosUserLanguagesHandler>();
    await handler.filterCatalog(['en'], (code) => code);
    await service.updateTopicSubscription(topic: 'video', enabled: true);
    expect(service.subscribedTopics, contains('video-lang-uk'));
    expect(service.subscribedTopics, isNot(contains('video-lang-en')));
  });

  test('enabling video topic subscribes to base and active language topics',
      () async {
    await service.updateTopicSubscription(topic: 'video', enabled: true);

    expect(service.subscribedTopics, contains('video'));
    expect(service.subscribedTopics, contains('video-lang-uk'));
    expect(service.unsubscribedTopics, contains('video-lang-en'));

    final topicStates = await service.getTopicStates();
    expect(topicStates['video'], isTrue);
  });

  test('enabling video before first visit uses the current locale', () async {
    await cache.removeValue(StorageKeys.videosAllLanguages);
    await getIt.reset();
    final handler = VideosUserLanguagesHandler(cache);
    getIt.registerSingleton(handler);

    await service.updateTopicSubscription(topic: 'video', enabled: true);

    expect(service.subscribedTopics, containsAll(['video', 'video-lang-uk']));
    expect(handler.languages, isEmpty);
  });

  test('disabling video topic unsubscribes from base and language topics',
      () async {
    await cache.saveMap(StorageKeys.notificationTopics, <String, dynamic>{
      'video': true,
    });

    await service.updateTopicSubscription(topic: 'video', enabled: false);

    expect(service.unsubscribedTopics, contains('video'));
    expect(service.unsubscribedTopics, contains('video-lang-uk'));
    expect(service.unsubscribedTopics, contains('video-lang-en'));

    final topicStates = await service.getTopicStates();
    expect(topicStates['video'], isFalse);
  });
}
