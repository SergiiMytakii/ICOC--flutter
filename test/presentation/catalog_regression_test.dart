import 'dart:async';
import 'package:flutter_html/flutter_html.dart' as html;
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/errors/failures.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/core/routes/app_router.dart';
import 'package:icoc/presentation/screen/q&a/widget/bottom_sheet_q&a_filter.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';
import 'package:icoc/presentation/screen/bible_study/widget/bottom_sheet_bible_study_filter.dart';
import 'package:icoc/presentation/screen/video/widget/bottom_sheet_video_filter.dart';
import 'package:icoc/core/user_state/new_items_local_store.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/bible_study/bible_study.dart';
import 'package:icoc/domain/model/notifications/notifications_model.dart';
import 'package:icoc/domain/model/playlist/playlist.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';
import 'package:icoc/domain/repository/bible_study_repository.dart';
import 'package:icoc/domain/repository/songs_repository.dart';
import 'package:icoc/domain/model/q&a/q&a_model.dart';
import 'package:icoc/domain/repository/q&a_repository.dart';
import 'package:icoc/presentation/bloc/q&a_bloc/list_q&a/q&a_bloc.dart';
import 'package:icoc/presentation/screen/q&a/q&a_screen.dart';
import 'package:icoc/domain/repository/notifications_repository.dart';
import 'package:icoc/presentation/screen/home/notifications_screen.dart';
import 'package:icoc/domain/repository/video_repository.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/main.dart' as app;
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/bloc/favorite_song_status_bloc/favorite_songs_status_bloc.dart';
import 'package:icoc/presentation/bloc/favorite_songs_list_bloc/favorite_songs_bloc.dart';
import 'package:icoc/presentation/bloc/font_size_bloc/font_size_bloc.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/bloc/video_bloc/video_bloc.dart';
import 'package:icoc/presentation/screen/bible_study/bible_study_screen.dart';
import 'package:icoc/presentation/screen/bible_study/one_lesson_screen.dart';
import 'package:icoc/presentation/screen/songs/one_song_screen.dart';
import 'package:icoc/presentation/screen/songs/song_book_screen.dart';
import 'package:icoc/presentation/screen/songs/widget/bottom_sheet_song_filter.dart';
import 'package:icoc/presentation/screen/video/list_topics_screen.dart';
import 'package:icoc/presentation/screen/video/list_videos_screen.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:wakelock_plus_platform_interface/wakelock_plus_platform_interface.dart';

import 'test_translations.dart';

class ReloadRepo extends Repo {
  final reload = Completer<Either<Failure, List<SongModel>>>();
  bool first = true;
  @override
  Future<Either<Failure, List<SongModel>>> getSongs() {
    if (!first) return reload.future;
    first = false;
    return super.getSongs();
  }
}

class WritableFavorites extends Repo {
  final ids = <int>{};
  final pending = Completer<void>();
  @override
  Future<Either<Failure, bool>> setFavoriteSong(int id, bool fav) async {
    if (fav) {
      await pending.future;
      ids.add(id);
    } else {
      ids.remove(id);
    }
    return const Right(true);
  }

  @override
  Future<Either<Failure, Set<int>>> getFavoriteSongs() async => Right({...ids});
}

class DelayedFavorites extends Repo {
  final first = Completer<Either<Failure, bool>>();

  @override
  Future<Either<Failure, bool>> getFavoriteSongStatus(int id) =>
      id == 11 ? first.future : super.getFavoriteSongStatus(id);
}

class CountRepo extends Repo {
  int count = 0;
  @override
  Future<Either<Failure, List<SongModel>>> getSongs() {
    count++;
    return super.getSongs();
  }
}

class Lock extends Fake implements WakelockPlusPlatformInterface {
  final changes = <bool>[];
  @override
  Future<void> toggle({required bool enable}) async {
    changes.add(enable);
  }
}

class Studies extends Fake implements BibleStudyRepository {
  List<Languages> available = [Languages.en, Languages.ru];
  @override
  Future<Either<Failure, List<BibleStudy>>> getBibleStudyList() async => Right([
        for (final l in available)
          BibleStudy.defaultBibleStudy.copyWith(id: l.index, lang: l, lessons: [
            Lesson(
                id: 1,
                title: 'Lesson-${l.name}',
                text: '<p>Hello</p><p>John 3:16</p>')
          ])
      ]);
}

class HistoryStudies extends Studies {
  bool includeNew = false;

  @override
  Future<Either<Failure, List<BibleStudy>>> getBibleStudyList() async => Right([
        for (final l in [Languages.en, Languages.ru])
          BibleStudy.defaultBibleStudy.copyWith(
            id: l.index,
            lang: l,
            lessons: [Lesson.defaultLesson.copyWith(id: 100 + l.index)],
          ),
        if (includeNew)
          BibleStudy.defaultBibleStudy.copyWith(id: 200, lang: Languages.en),
      ]);
}

class Cache extends Fake implements LocalCache {
  bool? savedSort;
  @override
  Future<void> saveBool(String k, bool v) async {
    savedSort = v;
  }

  final lists = <String, List<String>>{};
  final maps = <String, Map<String, dynamic>>{};
  @override
  Map<String, dynamic>? getMap(String k) => maps[k];
  @override
  Future<void> saveMap(String k, Map<String, dynamic> v) async {
    maps[k] = Map.of(v);
  }

  @override
  List<String>? getList(String k) => lists[k];
  @override
  Future<void> saveList(String k, List<String> v) async {
    lists[k] = v;
  }

  @override
  String? getString(String k) => 'en';
  @override
  bool getBool(String k) => false;
  @override
  double getDouble(String k) => 10;
}

class TopicRecorder extends PushNotificationService {
  TopicRecorder(super.localCache);
  final subscribed = <String>{};

  @override
  Future<void> subscribeTopicSafe(String topic) async {
    subscribed.add(topic);
  }

  @override
  Future<bool> unsubscribeTopicSafe(String topic) async =>
      subscribed.remove(topic);
}

class Messages extends Fake implements NotificationsRepository {
  @override
  Future<Either<Failure, List<NotificationsModel>>> getNotifications() async =>
      Right([
        for (final id in ['one', 'two'])
          NotificationsModel(id: id, notifications: [
            NotificationVersion(id: id, lang: 'en', title: id, text: 'message')
          ])
      ]);
}

class Questions extends Fake implements QandARepository {
  int count = 0;
  @override
  Future<Either<Failure, List<QandAModel>>> getArticles(
      {Languages? lang, OrderEnum? order}) async {
    count++;
    return Right([
      for (final id in [123, 789])
        QandAModel(
            id: id,
            documentRef: 'doc$id',
            title: 'Question $id',
            question: '',
            answer: '',
            lang: Languages.en)
    ]);
  }
}

class Catalog extends Fake implements VideoRepository {
  List<Languages> available = [Languages.en, Languages.ru];
  @override
  Future<Either<Failure, List<YoutubeVideo>>> fetchVideosFromPlaylist(
          String id) async =>
      Right([
        YoutubeVideo.defaultVideo().copyWith(
            playlistId: id,
            title: 'Video item',
            thumbnail: 'https://example.invalid/thumb.jpg')
      ]);

  @override
  Future<Either<Failure, List<Playlist>>> getVideoList() async => Right([
        for (final l in available)
          Playlist(
              id: l.index,
              title: 'catalog-${l.name}',
              playlistId: l.name,
              description: '',
              lang: l)
      ]);
}

class Repo extends Fake implements SongsRepository {
  @override
  Future<Either<Failure, bool>> getFavoriteSongStatus(int id) async =>
      const Right(false);
  @override
  Future<Either<Failure, bool>> setFavoriteSong(int id, bool fav) async =>
      const Right(false);
  @override
  Future<Either<Failure, bool>> insertAllSongsToLocalTable(
          List<SongModel> s) async =>
      const Right(true);
  @override
  Future<Either<Failure, List<SongModel>>> getSongs() async => Right([
        for (final id in [11, 12, 13])
          SongModel(id: id, songVersions: [
            SongVersion(
                id: id, lang: Languages.en, title: 'song$id', text: 'words')
          ])
      ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  setUpAll(() async {
    await Firebase.initializeApp();
  });
  final oldLock = wakelockPlusPlatformInstance;
  final oldLocale = app.locale;
  late Lock lock;
  late Cache cache;
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/firebase_analytics'),
            (call) async => null);
    lock = Lock();
    wakelockPlusPlatformInstance = lock;
    cache = Cache();
    getIt.registerSingleton<LocalCache>(cache);
    app.locale = 'en';
  });
  tearDown(() async {
    wakelockPlusPlatformInstance = oldLock;
    app.locale = oldLocale;
    await getIt.reset();
  });
  test('video keeps user choices across an empty or partial catalog', () async {
    final catalog = Catalog();
    final handler = VideosUserLanguagesHandler(cache);
    await handler.saveAllLanguages({'en': false, 'ru': true});
    final bloc = VideoBloc(catalog, handler);
    addTearDown(bloc.close);
    Future<VideoState> load(List<Languages> available) async {
      catalog.available = available;
      bloc.add(const VideoEvent.listRequested());
      return bloc.stream.firstWhere((s) => s is! VideoLoadingState);
    }

    expect(await load([]), isA<VideoEmptyState>());
    expect(VideosUserLanguagesHandler(cache).getActiveLanguages(), {'ru'});
    final partial = await load([Languages.en]) as GetVideoListSuccessState;
    expect(partial.topics.single.lang, Languages.en);
    final full =
        await load([Languages.en, Languages.ru]) as GetVideoListSuccessState;
    expect(full.topics.single.lang, Languages.ru);
  });

  test('study restores the saved selection after temporary unavailability',
      () async {
    final repo = Studies()..available = [];
    final handler = BibleStudyUserLanguagesHandler(cache);
    await handler.saveAllLanguages({'en': false, 'ru': true});
    final bloc = BibleStudyBloc(repo, handler, NewItemsLocalStore(cache));
    addTearDown(bloc.close);
    bloc.add(const BibleStudyEvent.listRequested());
    await bloc.stream.firstWhere((s) => s is BibleStudyEmptyState);
    expect(BibleStudyUserLanguagesHandler(cache).getActiveLanguages(), {'ru'});
    repo.available = [Languages.en, Languages.ru];
    bloc.add(const BibleStudyEvent.listRequested());
    final state =
        await bloc.stream.firstWhere((s) => s is GetBibleStudyListSuccessState)
            as GetBibleStudyListSuccessState;
    expect(state.topics.single.lang, Languages.ru);
  });

  for (final topic in ['video', 'biblestudy']) {
    testWidgets('editing a partial $topic filter keeps hidden choices in sync',
        (t) async {
      final service = TopicRecorder(cache);
      getIt.registerSingleton<PushNotificationService>(service);
      const available = [Languages.en, Languages.uk];
      final CatalogLanguages handler;
      final Widget filter;
      if (topic == 'video') {
        final videos =
            getIt.registerSingleton(VideosUserLanguagesHandler(cache));
        final bloc = getIt.registerSingleton(
            VideoBloc(Catalog()..available = available, videos));
        addTearDown(bloc.close);
        handler = videos;
        filter = const BottomSheetVideoFilter();
      } else {
        final study =
            getIt.registerSingleton(BibleStudyUserLanguagesHandler(cache));
        final bloc = getIt.registerSingleton(BibleStudyBloc(
            Studies()..available = available,
            study,
            NewItemsLocalStore(cache)));
        addTearDown(bloc.close);
        handler = study;
        filter = const BottomSheetBibleStudyFilter();
      }
      await handler.saveAllLanguages({'en': true, 'ru': true});
      await handler.filterCatalog(available, (lang) => lang.name);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: filter)));
      expect(find.byKey(const ValueKey('ru')), findsNothing);
      await t.tap(find.byKey(const ValueKey('uk')));
      await t.pumpAndSettle();
      expect(handler.getActiveLanguages(), {'en', 'uk'});
      final restored = topic == 'video'
          ? VideosUserLanguagesHandler(cache)
          : BibleStudyUserLanguagesHandler(cache);
      await restored.filterCatalog(['en', 'ru', 'uk'], (code) => code);
      expect(restored.getActiveLanguages(), {'en', 'ru', 'uk'});
      expect(service.subscribed,
          {'$topic-lang-en', '$topic-lang-uk', '$topic-lang-ru'});
    });
  }

  test('first video request uses locale loaded after dependency setup',
      () async {
    final h = VideosUserLanguagesHandler(cache);
    app.locale = 'ru';
    final b = VideoBloc(Catalog(), h);
    b.add(const VideoEvent.listRequested());
    final s = await b.stream.firstWhere((s) => s is GetVideoListSuccessState)
        as GetVideoListSuccessState;
    expect(s.topics.single.lang, Languages.ru);
    await b.close();
  });
  testWidgets('video header', (t) async {
    final h = VideosUserLanguagesHandler(cache);
    getIt.registerSingleton(h);
    final b = VideoBloc(Catalog(), h);
    getIt.registerSingleton(b);
    await t.pumpWidget(MaterialApp(
        home: BlocProvider.value(value: b, child: ListTopicsScreen())));
    await t.pumpAndSettle();
    expect(find.text('catalog-en'), findsOneWidget);
    await h.saveAllLanguages({'en': false, 'ru': true});
    b.add(const VideoEvent.listRequested());
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text('catalog-ru'), findsOneWidget);
    expect(find.text('RU'), findsOneWidget);
    await h.saveAllLanguages({'en': true, 'ru': true});
    b.add(const VideoEvent.listRequested());
    await t.pumpAndSettle();
    expect(find.text('EN +1'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Q&A filters content without promising or scheduling pushes',
      (t) async {
    final handler = getIt.registerSingleton(QandAUserLanguagesHandler(cache));
    await handler.saveAllLanguages({'en': true, 'ru': false});
    final bloc = getIt.registerSingleton(QandABloc(Questions(), handler));
    addTearDown(bloc.close);
    await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: BottomSheetQandAFilter())));
    expect(find.byType(LanguageNotificationHint), findsNothing);
    await t.tap(find.byKey(const ValueKey('ru')));
    await t.pumpAndSettle();
    expect(handler.getActiveLanguages(), {'ru'});
    expect(bloc.state, isA<GetQandASuccessState>());
  });

  test('push opens an ICOC song link with its translation and refreshes songs',
      () async {
    final messages = getIt.registerSingleton(NotificationsBloc(Messages()));
    final songs = getIt.registerSingleton(SongsBloc(
        Repo(), SongsUserLanguagesHandler(cache), NewItemsLocalStore(cache)));
    addTearDown(messages.close);
    addTearDown(songs.close);
    final service = PushNotificationService(cache);
    const path = '/songbook/songs/12?lang=uk';
    final loaded = songs.stream.firstWhere((s) => s is GetSongsSuccessState);
    service.openNotification({'link': '$ICOC_WEB_PAGE$path'});
    await loaded;
    expect(router.routeInformationProvider.value.uri.toString(), path);
    service.openNotification({'link': '$ICOC_WEB_PAGE/songbook/?lang=uk'});
    expect(router.routeInformationProvider.value.uri.toString(),
        '/songbook?lang=uk');
  });

  test('push keeps general, external and unknown destinations in the inbox',
      () async {
    final messages = getIt.registerSingleton(NotificationsBloc(Messages()));
    addTearDown(messages.close);
    final service = PushNotificationService(cache);
    for (final data in [
      {'topic': 'general-lang-uk', 'link': '/settings'},
      {'link': 'https://example.org/songbook'},
      {'link': 'https://icoc.netlify.app/video/unknown'},
      {'link': 'https://[bad'},
      {'link': 'https://icoc.netlify.app/video/listvideos/%FF'},
      {'link': 'https://icoc.netlify.app/songbook/songs/12?lang=%FF'},
      {'link': 123},
    ]) {
      service.openNotification({'link': 'settings'});
      expect(router.routeInformationProvider.value.uri.path, '/settings');
      service.openNotification(data);
      expect(router.routeInformationProvider.value.uri.path, '/notifications');
    }
    service.openNotification({'link': '/settings'},
        from: '/topics/general-lang-en');
    expect(router.routeInformationProvider.value.uri.path, '/notifications');
  });

  testWidgets('reading is explicit and preserves previous notification IDs',
      (t) async {
    cache.lists[StorageKeys.notifications] = ['older'];
    final bloc = getIt.registerSingleton(NotificationsBloc(Messages()));
    addTearDown(bloc.close);
    bloc.add(const NotificationsEvent.listRequested());
    await t.pumpWidget(MaterialApp(
        home: BlocProvider.value(value: bloc, child: NotificationsScreen())));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 6));
    expect(cache.lists[StorageKeys.notifications], ['older']);
    await t.tap(find.text('one'));
    await t.pumpAndSettle();
    expect(cache.lists[StorageKeys.notifications], ['older', 'one']);
    expect(
        bloc.notifications.singleWhere((n) => n.id == 'two').isRead, isFalse);
    await t.tap(find.byIcon(Icons.done_all));
    await t.pumpAndSettle();
    expect(cache.lists[StorageKeys.notifications], ['older', 'one', 'two']);
    expect(find.byIcon(Icons.done_all), findsNothing);
  });
  testWidgets(
      'questions wait for three characters even for IDs and clear old results',
      (t) async {
    final h = getIt.registerSingleton(QandAUserLanguagesHandler(cache));
    await h.saveAllLanguages({'en': true});
    final repo = Questions();
    final bloc = getIt.registerSingleton(QandABloc(repo, h));
    addTearDown(bloc.close);
    await t.pumpWidget(MaterialApp(
        home: BlocProvider.value(value: bloc, child: QuestionsAndAnswers())));
    await t.pumpAndSettle();
    expect(find.text('Question 789'), findsOneWidget);
    final field = find.byType(EditableText);
    await t.enterText(field, '123');
    await t.pumpAndSettle();
    expect(find.text('Question 123'), findsOneWidget);
    expect(find.text('Question 789'), findsNothing);
    final count = repo.count;
    for (final query in ['12', '1', 'ab']) {
      await t.enterText(field, query);
      await t.pumpAndSettle();
      expect(find.text('Question 123'), findsNothing);
      expect(find.text('short_question_search'.tr()), findsOneWidget);
      expect(repo.count, count);
    }
    await t.tap(find.text('reset_search'.tr()));
    await t.pumpAndSettle();
    expect(find.text('Question 789'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  test('notifications prefer translation and retain English fallback', () {
    app.locale = 'ru';
    final message = NotificationsModel.defaultNotification();
    final localized = message.addVersion(
        title: 'Title', description: '', text: '', lang: 'ru');
    final items = filterNotificationsByLang([message, localized]);
    expect(items.map((n) => n.notifications.single.lang), ['en', 'ru']);
    expect(localized.notifications, hasLength(2));
  });
  FavoriteSongStatusBloc favoriteStatus(Repo repo) {
    final list = FavoriteSongsListBloc(repo, SongsUserLanguagesHandler(cache));
    addTearDown(list.close);
    return FavoriteSongStatusBloc(repo, list);
  }

  test('late favorite status cannot override the next song', () async {
    final repo = DelayedFavorites();
    final bloc = favoriteStatus(repo);
    bloc.add(const FavoriteSongStatusEvent.statusRequested(id: 11));
    await bloc.stream.firstWhere((s) => s is FavoriteSongStatusLoadingState);
    bloc.add(const FavoriteSongStatusEvent.statusRequested(id: 12));
    final current = await bloc.stream
        .firstWhere((s) => s is GetFavoriteSongStatusSuccessState);
    expect((current as GetFavoriteSongStatusSuccessState).isFavorite, isFalse);
    repo.first.complete(const Right(true));
    await bloc.close();
    expect(bloc.state, current);
  });

  test('late save refreshes favorites without changing the open song',
      () async {
    final repo = WritableFavorites();
    final list = FavoriteSongsListBloc(repo, SongsUserLanguagesHandler(cache));
    final bloc = FavoriteSongStatusBloc(repo, list);
    addTearDown(list.close);
    addTearDown(bloc.close);
    bloc.add(const FavoriteSongStatusEvent.setStatusRequested(
        id: 11, isFavorite: true));
    await bloc.stream.firstWhere((s) => s is FavoriteSongStatusLoadingState);
    bloc.add(const FavoriteSongStatusEvent.statusRequested(id: 12));
    await bloc.stream.firstWhere((s) => s is GetFavoriteSongStatusSuccessState);
    final added =
        list.stream.firstWhere((s) => s is GetFavoriteSongsSuccessState);
    repo.pending.complete();
    expect(((await added) as GetFavoriteSongsSuccessState).songs.single.id, 11);
    expect(bloc.state,
        const FavoriteSongStatusState.success(id: 12, isFavorite: false));

    final removed =
        list.stream.firstWhere((s) => s is GetFavoriteSongsSuccessState);
    expect(await bloc.saveFavorite(11, false), isNull);
    expect(((await removed) as GetFavoriteSongsSuccessState).songs, isEmpty);
  });

  test('failed favorite write cannot confirm success', () async {
    final b = favoriteStatus(Repo());
    addTearDown(b.close);
    b.add(const FavoriteSongStatusEvent.setStatusRequested(
        id: 12, isFavorite: true));
    expect(
        await b.stream.firstWhere((s) => s is! FavoriteSongStatusLoadingState),
        isA<FavoriteSongStatusErrorState>());
  });
  test('changing a number during a refresh uses the refreshed catalog',
      () async {
    final repo = ReloadRepo();
    final bloc = SongsBloc(
        repo, SongsUserLanguagesHandler(cache), NewItemsLocalStore(cache));
    bloc.add(const SongsEvent.songsRequested());
    await bloc.stream.firstWhere((s) => s is GetSongsSuccessState);
    bloc.add(const SongsEvent.songsRequested());
    await bloc.stream.firstWhere((s) => s is SongsLoadingState);
    bloc.add(const SongsEvent.searchByNumber('11'));
    await Future.delayed(Duration.zero);
    repo.reload.complete(const Right(<SongModel>[]));
    await Future.delayed(Duration.zero);
    await bloc.close();
    expect(bloc.state, const SongsState.empty());
    expect(bloc.allSongs, isEmpty);
  });

  test('study history survives a language round trip and detects new topics',
      () async {
    final repo = HistoryStudies();
    final handler = BibleStudyUserLanguagesHandler(cache);
    final bloc = BibleStudyBloc(repo, handler, NewItemsLocalStore(cache));
    addTearDown(bloc.close);

    Future<GetBibleStudyListSuccessState> load(String lang) async {
      await handler.saveAllLanguages({lang: true});
      bloc.add(const BibleStudyEvent.listRequested());
      return await bloc.stream
              .firstWhere((s) => s is GetBibleStudyListSuccessState)
          as GetBibleStudyListSuccessState;
    }

    expect((await load('en')).unreadCount, 0);
    expect((await load('ru')).unreadCount, 2);
    bloc.add(const BibleStudyEvent.screenOpened());
    await bloc.stream.firstWhere(
        (s) => s is GetBibleStudyListSuccessState && s.unreadCount == 0);
    repo.includeNew = true;
    final back = await load('en');
    expect(back.newTopicIds, {200});
    expect(back.newLessonIds, isEmpty);
    expect(back.unreadCount, 1);
  });

  test('number search preserves the known songs', () async {
    final st = NewItemsLocalStore(cache);
    final b = SongsBloc(Repo(), SongsUserLanguagesHandler(cache), st);
    Future<GetSongsSuccessState> load(SongsEvent e) async {
      b.add(e);
      return await b.stream.firstWhere((s) => s is GetSongsSuccessState)
          as GetSongsSuccessState;
    }

    await load(const SongsEvent.songsRequested());
    expect(st.getKnownSongIds(), {11, 12, 13});
    await load(const SongsEvent.searchByNumber('12'));
    b.add(const SongsEvent.screenOpened());
    await Future.delayed(Duration.zero);
    expect(st.getKnownSongIds(), {11, 12, 13});
    final s = await load(const SongsEvent.songsRequested());
    expect(s.newSongIds, isEmpty);
    await b.close();
  });
  testWidgets('lesson link works outside filters and releases screen lock',
      (t) async {
    final h = BibleStudyUserLanguagesHandler(cache);
    await h.saveAllLanguages({'en': false, 'ru': true});
    final b = BibleStudyBloc(Studies(), h, NewItemsLocalStore(cache));
    b.add(const BibleStudyEvent.listRequested());
    final f = FontSizeBloc()..add(const FontSizeRequested());
    await t.pump();
    for (final l in [Languages.ru, Languages.en]) {
      await t.pumpWidget(MaterialApp(
          home: MultiBlocProvider(providers: [
        BlocProvider.value(value: b),
        BlocProvider.value(value: f)
      ], child: OneLessonScreen(lessonId: '1', topicId: l.index.toString()))));
      await t.pumpAndSettle();
      expect(find.text('Lesson-${l.name}'), findsOneWidget);
    }
    final linked = t.widget<html.Html>(find.byType(html.Html)).data!;
    expect(linked, contains('bible://lookup'));
    expect(h.getActiveLanguages(), {'ru'});
    await t.pumpWidget(const SizedBox());
    expect(lock.changes, [true, false]);
  });
  testWidgets('share extra chord tab', (t) async {
    final h = SongsUserLanguagesHandler(cache);
    final b = SongsBloc(Repo(), h, NewItemsLocalStore(cache));
    final status = favoriteStatus(Repo());
    getIt.registerSingleton(status);
    getIt.registerSingleton(b);
    const v =
        SongVersion(id: 1, lang: Languages.en, title: 'song', text: 'words');
    b.allSongs = [
      const SongModel(id: 12, songVersions: [v])
    ];
    b.rawSongs = [
      SongModel(id: 12, songVersions: [
        v,
        v.copyWith(
            lang: Languages.ru, isChords: true, id: 2, text: 'chord text')
      ])
    ];
    await t.pumpWidget(MaterialApp(
        home: MultiBlocProvider(providers: [
      BlocProvider.value(value: b),
      BlocProvider.value(value: status),
      BlocProvider.value(value: FontSizeBloc())
    ], child: const OneSongScreen(songId: '12', primaryLang: 'en'))));
    await t.pumpAndSettle();
    await t.tap(find.byType(Tab).last);
    await t.pumpAndSettle();
    String? share;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/share'), (call) async {
      share = call.arguments['text'] as String;
      return null;
    });
    await t.tap(find.byIcon(Icons.share));
    await t.pump();
    expect(share, contains('lang=ru'));
    expect(share, contains('chord text'));
    await t.pumpWidget(const SizedBox());
  });
  test('song primary language must be among the active languages', () async {
    final handler = SongsUserLanguagesHandler(cache);
    await handler.saveAllLanguages({'en': false, 'ru': true});
    expect(handler.primaryLang, 'ru');
    await handler.saveAllLanguages({'en': true, 'ru': true});
    expect(handler.primaryLang, 'en');
  });
  testWidgets('song header hides the language when the last selection is off',
      (t) async {
    final handler = SongsUserLanguagesHandler(cache);
    getIt.registerSingleton(handler);
    final bloc = SongsBloc(Repo(), handler, NewItemsLocalStore(cache));
    getIt.registerSingleton(bloc);
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await t.pumpWidget(EasyLocalization(
        supportedLocales: const [Locale('en')],
        startLocale: const Locale('en'),
        path: 'assets/translations',
        assetLoader: TestTranslations(),
        child: Builder(
            builder: (context) => MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                home: BlocProvider.value(
                    value: bloc,
                    child: const Scaffold(body: SongBookScreen()))))));
    await t.pumpAndSettle();
    expect(find.text('EN'), findsOneWidget);
    final search = find.byType(EditableText);
    await t.enterText(search, '11');
    await t.pumpAndSettle();
    expect(find.text('song11'), findsOneWidget);
    await t.enterText(search, '1');
    await t.pumpAndSettle();
    expect(find.text('song11'), findsNothing);
    await t.tap(find.text('reset_search'.tr()));
    await t.pumpAndSettle();
    expect(find.text('song12'), findsOneWidget);
    await handler.saveAllLanguages({'en': false});
    bloc.add(const SongsEvent.songsRequested());
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(bloc.state, isA<EmptySongsState>());
    expect(find.text('EN'), findsNothing);
    expect(find.text('Add more languages in the filter.'.tr()), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('sorting keeps the selected order on repeated taps', (t) async {
    final h = SongsUserLanguagesHandler(cache);
    getIt.registerSingleton(h);
    final b = SongsBloc(Repo(), h, NewItemsLocalStore(cache));
    getIt.registerSingleton(b);
    await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: BottomSheetSongsFilter())));
    await t.tap(find.text('By number'.tr()));
    await t.pumpAndSettle();
    expect(cache.savedSort ?? false, isFalse);
    await t.tap(find.text('By title'.tr()));
    await t.pumpAndSettle();
    expect(cache.savedSort, isTrue);
    await t.tap(find.text('By title'.tr()));
    await t.pumpAndSettle();
    expect(cache.savedSort, isTrue);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('missing song translation uses available text without reloading',
      (t) async {
    final h = SongsUserLanguagesHandler(cache);
    getIt.registerSingleton(h);
    final repo = CountRepo();
    final b = SongsBloc(repo, h, NewItemsLocalStore(cache));
    final status = favoriteStatus(repo);
    getIt.registerSingleton(status);
    getIt.registerSingleton(b);
    b.add(const SongsEvent.songsRequested());
    await t.pump();
    await t.pumpWidget(MaterialApp(
        home: MultiBlocProvider(providers: [
      BlocProvider.value(value: b),
      BlocProvider.value(value: status),
      BlocProvider.value(value: FontSizeBloc())
    ], child: const OneSongScreen(songId: '12', primaryLang: 'ru'))));
    for (var i = 0; i < 6; i++) await t.pump(const Duration(milliseconds: 20));

    expect(repo.count, 1);
    expect(h.getActiveLanguages(), {'en'});
    expect(find.byType(Tab), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    expect(lock.changes, [true, false]);
  });
  testWidgets('Bible study header follows changed selection', (t) async {
    final h = BibleStudyUserLanguagesHandler(cache);
    getIt.registerSingleton(h);
    final b = BibleStudyBloc(Studies(), h, NewItemsLocalStore(cache));
    getIt.registerSingleton(b);
    b.add(const BibleStudyEvent.listRequested());
    await t.pump();
    await t.pumpWidget(MaterialApp(
        home: BlocProvider.value(value: b, child: const BibleStudyScreen())));
    await t.pumpAndSettle();
    expect(find.text('EN'), findsOneWidget);
    await h.saveAllLanguages({'en': false, 'ru': true});
    b.add(const BibleStudyEvent.listRequested());
    await t.pump();
    await t.pumpAndSettle();
    expect(find.text('RU'), findsOneWidget);
  });
  testWidgets('refreshing video catalog keeps the open playlist', (t) async {
    final h = VideosUserLanguagesHandler(cache);
    final b = VideoBloc(Catalog(), h);
    getIt.registerSingleton(b);
    await t.pumpWidget(MaterialApp(
        home: BlocProvider.value(
            value: b, child: ListVideosScreen(playlistId: 'a'))));
    await t.pumpAndSettle();
    expect(find.text('Video item'), findsOneWidget);
    b.add(const VideoEvent.listRequested());
    await t.pump();
    await t.pumpAndSettle();
    expect(b.state, isA<GetVideoListSuccessState>());
    expect(find.text('Video item'), findsOneWidget);
  });
}
