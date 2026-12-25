import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/domain/data_sources/local/local_bible_db_data_source.dart';
import 'package:icoc/domain/model/bible/bible_reference.dart';
import 'package:icoc/domain/model/bible/bible_translation.dart';
import 'package:icoc/domain/model/bible/bible_verse_result.dart';
import 'package:icoc/presentation/widget/bible_verse_dialog.dart';
import 'package:icoc/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_translations.dart';

class _Bible implements LocalBibleDB {
  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<List<BibleTranslation>> getAvailableTranslations() async => const [
        BibleTranslation(code: 'first', name: 'English (Today)'),
        BibleTranslation(code: 'second', name: 'Second'),
      ];

  @override
  Future<BibleVerseResult> getReference(BibleReference reference,
          {required String translationCode}) async =>
      BibleVerseResult(
        reference: reference,
        translationCode: translationCode,
        translationName: translationCode,
        verses: [BibleVerseLine(chapter: 1, verse: 1, text: translationCode)],
      );
}

void main() {
  for (final theme in [myLightTheme, myDarkTheme]) {
    testWidgets(
        'Verse and translation picker fit narrow screens in ${theme.brightness}',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({});
      await EasyLocalization.ensureInitialized();
      final border = OutlineInputBorder(
        borderSide: BorderSide(color: theme.colorScheme.outline),
      );
      await tester.pumpWidget(EasyLocalization(
        supportedLocales: const [Locale('en')],
        path: 'assets/translations',
        assetLoader: TestTranslations(),
        child: Builder(
            builder: (context) => MaterialApp(
                  locale: context.locale,
                  localizationsDelegates: context.localizationDelegates,
                  supportedLocales: context.supportedLocales,
                  theme: theme.copyWith(
                      inputDecorationTheme: theme.inputDecorationTheme
                          .copyWith(enabledBorder: border)),
                  home: BibleVerseDialog(
                    bibleDb: _Bible(),
                    initialTranslationCode: 'first',
                    reference: const BibleReference(
                        bookId: 1,
                        chapterStart: 1,
                        verseStart: 1,
                        originalLabel: 'Genesis 1:1'),
                  ),
                )),
      ));
      await tester.pumpAndSettle();
      final panel = tester.widget<Material>(find
          .descendant(of: find.byType(Dialog), matching: find.byType(Material))
          .first);
      expect(panel.color, theme.colorScheme.surfaceContainer);
      final picker = tester.widget<InputDecorator>(find.byType(InputDecorator));
      expect(picker.decoration.enabledBorder, border);
      expect(find.text('1 first'), findsOneWidget);
      final selected = find.text('English (Today)');
      expect(tester.renderObject<RenderParagraph>(selected).didExceedMaxLines,
          isFalse);
      expect(tester.getSize(selected).height, greaterThan(40));
      expect(
          tester.getBottomLeft(selected).dy,
          lessThanOrEqualTo(
              tester.getBottomLeft(find.byType(InputDecorator)).dy));
      await tester.tap(selected);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second').last);
      await tester.pumpAndSettle();
      expect(find.text('1 second'), findsOneWidget);
    });
  }
}
