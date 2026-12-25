import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/presentation/bloc/font_size_bloc/font_size_bloc.dart';
import 'package:icoc/presentation/screen/songs/widget/song_version_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/domain/model/youtube_video/youtube_video.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/screen/songs/widget/song_card.dart';
import 'package:icoc/presentation/screen/songs/widget/song_card_highlighting.dart';
import 'package:icoc/theme.dart';
import 'package:icoc/core/user_languages.dart';

import 'test_translations.dart';

class _Cache extends Fake implements LocalCache {
  @override
  double? getDouble(String key) => null;
  @override
  Map<String, dynamic>? getMap(String key) => {'en': true};

  @override
  String? getString(String key) => 'en';
}

void main() {
  setUp(() {
    final cache = getIt.registerSingleton<LocalCache>(_Cache());
    getIt.registerSingleton(SongsUserLanguagesHandler(cache));
  });
  tearDown(() => getIt.reset());

  for (final theme in [myLightTheme, myDarkTheme]) {
    final colors = theme.colorScheme;
    testWidgets('Search scales and keeps words separate in ${theme.brightness}',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: SizedBox(
              width: 320,
              child: SongCardWithHighlighting(
                song: SongVersionLocal(
                    id: 123,
                    lang: 'en',
                    title: 'The [test  title',
                    text: '<p>[Verse 1] [test  result</p>'),
              ),
            ),
          ),
        ),
      ));
      for (final line in ['The test title', '[Verse 1] test result']) {
        final rich =
            tester.widget<RichText>(find.text(line, findRichText: true));
        expect(rich.textScaler.scale(16), 24);
        final hit = rich.text.getSpanForPosition(
          TextPosition(offset: line.indexOf('test')),
        )!;
        expect(hit.style?.color, colors.primary);
        expect(hit.style?.fontWeight, FontWeight.bold);
      }
    });

    testWidgets(
        'Song rows distinguish new, video and preview in ${theme.brightness}',
        (tester) async {
      const title = 'A long example title for a narrow screen';
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: SongCard(
              isNew: true,
              slideActions: const [SizedBox()],
              song: SongModel(id: 123, songVersions: [
                SongVersion(
                    id: 123,
                    lang: Languages.en,
                    title: title,
                    text: '<p>Preview</p>',
                    youtubeVideos: [YoutubeVideo.defaultVideo()]),
              ]),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text(title)).maxLines, 2);
      expect(tester.widget<Text>(find.text('Preview')).style?.color,
          colors.onSurfaceVariant);
      expect(tester.widget<Icon>(find.byIcon(Icons.videocam_outlined)).color,
          colors.onSurfaceVariant);
      expect(
          tester.widget<Icon>(find.byIcon(Icons.circle)).color, colors.error);
    });

    for (final html in [false, true]) {
      testWidgets('Chord contrast in ${theme.brightness}, HTML $html',
          (tester) async {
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
                    home: Scaffold(
                      body: BlocProvider(
                        create: (_) => FontSizeBloc()
                          ..add(const FontSizeEvent.requested()),
                        child: SongVersionTab(
                            songVersion: SongVersion(
                          id: 1,
                          lang: Languages.en,
                          isChords: true,
                          title: 'Preview',
                          text: html ? '<p>Am<br>Am</p>' : 'Am\nAm',
                        )),
                      ),
                    ),
                  )),
        ));
        await tester.pumpAndSettle();
        final rendered = tester
            .widgetList<RichText>(find.byType(RichText))
            .map((widget) => widget.text)
            .firstWhere((span) => span.toPlainText().contains('Am'));
        final chord = rendered.getSpanForPosition(
            TextPosition(offset: rendered.toPlainText().indexOf('Am')))!;
        expect(chord.style?.color, colors.primary);
        expect(chord.style?.fontWeight, FontWeight.bold);
      });
    }
  }
}
