import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/helpers/in_app_review_helper.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/home_menu_cubit.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_event.dart';
import 'package:icoc/presentation/bloc/insights/insights_state.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/presentation/bloc/songs_bloc/songs_bloc.dart';
import 'package:icoc/presentation/screen/home/home_screen.dart';
import 'package:icoc/theme.dart';
import 'package:rate_my_app/rate_my_app.dart' show RateMyApp;
import 'package:shared_preferences/shared_preferences.dart';

import 'test_translations.dart';

class _NoReviewPrompt extends Fake implements RateMyApp {
  @override
  Future<void> init() async {}

  @override
  bool get shouldOpenDialog => false;
}

class _Songs extends MockBloc<SongsEvent, SongsState> implements SongsBloc {}

class _Insights extends MockBloc<InsightsEvent, InsightsState>
    implements InsightsBloc {}

class _Study extends MockBloc<BibleStudyEvent, BibleStudyState>
    implements BibleStudyBloc {}

class _Notifications extends MockBloc<NotificationsEvent, NotificationsState>
    implements NotificationsBloc {}

void main() {
  for (final (theme, language, first, second, contacts) in [
    (myLightTheme, 'ru', 'Песни', 'Инсайты', 'Контакты церквей'),
    (
      myDarkTheme,
      'sv',
      'Sångbok',
      'Insikter',
      'Församlingarnas kontaktuppgifter'
    ),
  ]) {
    testWidgets(
      'Globe selection and labels in $language with ${theme.brightness}',
      (tester) async {
        final original = rateMyApp;
        rateMyApp = _NoReviewPrompt();
        addTearDown(() => rateMyApp = original);
        SharedPreferences.setMockInitialValues({});
        await EasyLocalization.ensureInitialized();
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = const Size(720, 1600);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final documents = StreamController<Map<String, dynamic>?>(sync: true);
        final menu = HomeMenuCubit(documents.stream);
        addTearDown(documents.close);
        addTearDown(menu.close);
        documents.add(null);
        final songs = _Songs();
        final insights = _Insights();
        final study = _Study();
        final notifications = _Notifications();
        whenListen(
          songs,
          const Stream<SongsState>.empty(),
          initialState: const SongsState.success(songs: [], unreadCount: 19),
        );
        whenListen(
          insights,
          const Stream<InsightsState>.empty(),
          initialState: const InsightsState.loaded(posts: [], unreadCount: 1),
        );
        whenListen(
          study,
          const Stream<BibleStudyState>.empty(),
          initialState: const BibleStudyState.initial(),
        );
        whenListen(
          notifications,
          const Stream<NotificationsState>.empty(),
          initialState: const NotificationsState.initial(),
        );
        getIt.registerSingleton<NotificationsBloc>(notifications);
        addTearDown(() => getIt.unregister<NotificationsBloc>());

        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: [Locale(language)],
            startLocale: Locale(language),
            path: 'assets/translations',
            assetLoader: TestTranslations(),
            child: Builder(
              builder: (context) => MaterialApp(
                theme: theme,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home: MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: menu),
                    BlocProvider<SongsBloc>.value(value: songs),
                    BlocProvider<InsightsBloc>.value(value: insights),
                    BlocProvider<BibleStudyBloc>.value(value: study),
                    BlocProvider<NotificationsBloc>.value(value: notifications),
                  ],
                  child: const HomeScreen(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('9+'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
        final selected = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        );
        expect(
          find.descendant(of: selected, matching: find.text(first)),
          findsOneWidget,
        );
        final marker = find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == const Color(0xFF83C5FF),
        );
        expect(find.descendant(of: selected, matching: marker), findsOneWidget);
        await tester.drag(find.text(first), const Offset(0, -160));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(
          find.descendant(of: selected, matching: find.text(second)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: selected, matching: find.text(first)),
          findsNothing,
        );
        expect(
            tester.widget<Text>(find.text(second)).style?.color, Colors.white);
        expect(tester.widget<Text>(find.text(first)).style?.color,
            isNot(Colors.white));

        await tester.pump(const Duration(seconds: 9));
        await tester.pump(const Duration(seconds: 3));
        expect(find.descendant(of: selected, matching: find.text(second)),
            findsOneWidget);
        for (var i = 0; i < 3; i++) {
          await tester.dragFrom(const Offset(180, 400), const Offset(0, 160));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.descendant(of: selected, matching: find.text(contacts)),
            findsOneWidget);
        final bounds = tester.getRect(find.text(contacts));
        expect(bounds.right, lessThanOrEqualTo(360));
        expect(bounds.left, greaterThan(0));
        // Preserve the selected route even when its index changes.
        documents.add({
          'comics': {'visible': false}
        });
        await tester.pump();
        await tester.pump();
        expect(find.descendant(of: selected, matching: find.text(contacts)),
            findsOneWidget);
        expect(find.byIcon(Icons.auto_stories_outlined), findsNothing);
        // Hiding the selected item must immediately leave a valid selection.
        documents.add({
          'comics': {'visible': false},
          'churchContacts': {'visible': false}
        });
        await tester.pump();
        await tester.pump();
        expect(find.text(contacts), findsNothing);
        expect(find.descendant(of: selected, matching: find.text(first)),
            findsOneWidget);
        documents.add({
          'comics': {'visible': true},
          'churchContacts': {'visible': true}
        });
        await tester.pump();
        await tester.pump();
        for (var i = 0; i < 2; i++) {
          await tester.dragFrom(const Offset(180, 400), const Offset(0, 160));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.descendant(of: selected, matching: find.text(contacts)),
            findsOneWidget);
        expect(find.byIcon(Icons.auto_stories_outlined), findsOneWidget);
        final navigator = Navigator.of(tester.element(find.byType(HomeScreen)));
        navigator
            .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
        await tester.pumpAndSettle();
        navigator.pop();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 9));
        await tester.pump(const Duration(seconds: 3));
        expect(find.descendant(of: selected, matching: find.text(contacts)),
            findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
