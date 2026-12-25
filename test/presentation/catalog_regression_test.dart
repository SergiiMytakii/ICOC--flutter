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
  @override
  Future<Either<Failure, List<BibleStudy>>> getBibleStudyList() async => Right([
        for (final l in [Languages.en, Languages.ru])
          BibleStudy.defaultBibleStudy.copyWith(id: l.index, lang: l, lessons: [
            Lesson(
                id: 1,
                title: 'Lesson-${l.name}',
                text: '<p>Hello</p><p>John 3:16</p>')
          ])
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
        for (final l in [Languages.en, Languages.ru])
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
  test('failed favorite write cannot confirm success', () async {
    final b = FavoriteSongStatusBloc(Repo());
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
    final status = FavoriteSongStatusBloc(Repo());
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
    final status = FavoriteSongStatusBloc(repo);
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
