import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/domain/model/feedback/feedback_model.dart';
import 'package:icoc/domain/model/notifications/notifications_model.dart';
import 'package:icoc/presentation/screen/home/widget/notification_card.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/feedback_bloc/feedback_bloc.dart';
import 'package:icoc/presentation/screen/feedback/feedback_screen.dart';
import 'package:icoc/presentation/screen/feedback/widget/feedback_form.dart';
import 'package:icoc/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_translations.dart';

class _Feedback extends MockBloc<FeedbackEvent, FeedbackState>
    implements FeedbackBloc {
  final events = <FeedbackEvent>[];
  @override
  void add(FeedbackEvent event) => events.add(event);
}

Future<void> render(WidgetTester tester, ThemeData theme, Widget home) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  SharedPreferences.setMockInitialValues({});
  await EasyLocalization.ensureInitialized();
  await tester.pumpWidget(EasyLocalization(
    supportedLocales: const [Locale('ru')],
    startLocale: const Locale('ru'),
    path: 'assets/translations',
    assetLoader: TestTranslations(),
    child: Builder(
        builder: (context) => MaterialApp(
              theme: theme,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: home,
            )),
  ));
  await tester.pumpAndSettle();
}

Future<void> openForm(WidgetTester tester, ThemeData theme) async {
  await render(
      tester,
      theme,
      Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                  onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const FeedbackForm()),
                  child: const Text('Open')))));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Feedback preserves trimming and skips blank messages',
      (tester) async {
    final feedback = _Feedback();
    getIt.registerSingleton<FeedbackBloc>(feedback);
    addTearDown(() => getIt.unregister<FeedbackBloc>());
    await openForm(tester, myLightTheme);
    Future<void> submit(String name, String message) async {
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, name);
      await tester.enterText(fields.last, message);
      await tester.tap(find.widgetWithText(FilledButton, 'Отправить отзыв'));
      await tester.pumpAndSettle();
      expect(find.byType(FeedbackForm), findsNothing);
    }

    await submit('Мария', '   ');
    expect(feedback.events, isEmpty);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await submit('   ', ' Спасибо! ');
    expect(feedback.events,
        [const FeedbackEvent.insertRequested(name: '', feedback: 'Спасибо!')]);
  });

  for (final link in [
    'https://icoc.netlify.app/songbook?lang=uk',
    'https://example.org/news'
  ]) {
    testWidgets('A notification opens $link and keeps its target',
        (tester) async {
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => Scaffold(
                  body: ListView(children: [
                    NotificationCard(
                      notification: NotificationsModel(id: '1', notifications: [
                        NotificationVersion(
                            id: 'ru',
                            lang: 'ru',
                            title: 'Новое сообщение',
                            text: '<p>Проверьте <b>обновления</b></p>',
                            link: link),
                      ]),
                      onMarkAsRead: (_) =>
                          fail('The link must not also tap its parent'),
                    )
                  ]),
                )),
        GoRoute(
            path: '/songbook',
            builder: (_, state) => Text(state.uri.toString())),
        GoRoute(
            path: '/webview',
            builder: (_, state) => Text(state.extra as String)),
      ]);
      addTearDown(router.dispose);
      await render(tester, myDarkTheme,
          MaterialApp.router(routerConfig: router, theme: myDarkTheme));
      await tester.tap(find.text('Открыть'));
      await tester.pumpAndSettle();
      expect(
          find.text(
              link.contains('icoc.netlify.app') ? '/songbook?lang=uk' : link),
          findsOneWidget);
    });
  }

  for (final theme in [myLightTheme, myDarkTheme]) {
    testWidgets('Long names and replies wrap in ${theme.brightness}',
        (tester) async {
      const entry = FeedbackModel(
        id: 'one',
        text: 'Как добавить перевод песни?',
        name: 'Очень длинное имя автора отзыва',
        date: '2026-12-01',
        comment: 'Откройте песенник и выберите язык.',
      );
      await render(
          tester,
          theme,
          const Scaffold(
              body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.4)),
            child: SingleChildScrollView(child: FeedbackEntry(feedback: entry)),
          )));
      expect(find.text(entry.name), findsOneWidget);
      expect(find.text('01.12.2026'), findsOneWidget);
      expect(find.text(entry.comment!), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Feedback validation stays above the keyboard in ${theme.brightness}',
        (tester) async {
      final feedback = _Feedback();
      getIt.registerSingleton<FeedbackBloc>(feedback);
      addTearDown(() => getIt.unregister<FeedbackBloc>());
      await openForm(tester, theme);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'Отправить отзыв');
      expect(tester.getBottomLeft(submit).dy, lessThanOrEqualTo(340));
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('Please enter your name'.tr()), findsOneWidget);
      final error = find.text('Please enter your feedback'.tr());
      await tester.ensureVisible(error);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(error).dy,
          lessThan(tester.getTopLeft(submit).dy));
      expect(feedback.events, isEmpty);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.first, ' Мария ');
      await tester.enterText(fields.last, ' Спасибо! ');
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(feedback.events, [
        const FeedbackEvent.insertRequested(name: 'Мария', feedback: 'Спасибо!')
      ]);
      expect(find.byType(FeedbackForm), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
