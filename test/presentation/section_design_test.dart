import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart' as html;
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/presentation/widget/reading_styles.dart';
import 'package:icoc/presentation/widget/section_list_tile.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';
import 'package:icoc/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_translations.dart';

void main() {
  for (final theme in [myLightTheme, myDarkTheme]) {
    testWidgets(
        'Reading links keep their target and contrast in ${theme.brightness}',
        (tester) async {
      String? tapped;
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
            body: Builder(
                builder: (context) => html.Html(
                      data:
                          '<p><span style="color:#bbff00;background-color:white">Reading</span> '
                          '<mark>Highlight</mark> '
                          '<a href="https://example.org/ref"><b>Reference</b></a></p>',
                      style: readingStyles(context, 16),
                      onLinkTap: (url, _, __) => tapped = url,
                    ))),
      ));
      await tester.pumpAndSettle();
      final text = tester
          .widgetList<RichText>(find.byType(RichText))
          .map((item) => item.text)
          .firstWhere((span) => span.toPlainText().contains('Reference'));
      // flutter_html stores the background on the enclosing tag span.
      Iterable<InlineSpan> spans(InlineSpan parent) sync* {
        yield parent;
        if (parent is TextSpan) {
          for (final child in parent.children ?? const <InlineSpan>[]) {
            yield* spans(child);
          }
        }
      }

      Color? backgroundOf(String word) => spans(text)
          .where((span) => span.toPlainText().contains(word))
          .map((span) => span.style?.backgroundColor)
          .nonNulls
          .lastOrNull;

      TextStyle? styleOf(String word) => text
          .getSpanForPosition(
              TextPosition(offset: text.toPlainText().indexOf(word)))
          ?.style;
      expect(styleOf('Reading')?.color, theme.colorScheme.onSurface);
      expect(styleOf('Highlight')?.color, theme.colorScheme.onSurface);
      expect(
          backgroundOf('Highlight'), theme.colorScheme.surfaceContainerHighest);
      expect(backgroundOf('Reading'), Colors.transparent);
      expect(styleOf('Reference')?.color, theme.colorScheme.primary);
      expect(styleOf('Reference')?.decoration, TextDecoration.underline);
      await tester.tapOnText(find.textRange.ofSubstring('Reference'));
      expect(tapped, 'https://example.org/ref');
    });

    testWidgets(
        'Long numbered entries and unread markers in ${theme.brightness}',
        (tester) async {
      var taps = 0;
      const title = 'Какие есть переводы и как читать длинные главы?';
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
            body: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
          child: SizedBox(
              width: 320,
              child: Column(children: [
                SectionListTile(
                    title: title,
                    number: 1661,
                    isNew: true,
                    onTap: () => taps++),
                SectionListTile(
                    title: 'Темы',
                    icon: Icons.menu_book_outlined,
                    onTap: () {}),
              ])),
        )),
      ));
      await tester.pumpAndSettle();
      expect(find.text('1661'), findsOneWidget);
      expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
      expect(tester.widget<Icon>(find.byIcon(Icons.circle)).color,
          theme.colorScheme.error);
      expect(
          tester.getRect(find.text(title)).right,
          lessThan(
              tester.getRect(find.byIcon(Icons.chevron_right).first).left));
      await tester.tap(find.text(title));
      expect(taps, 1);
    });

    for (final onlyOne in [true, false]) {
      testWidgets(
          'Language names and selection onlyOne=$onlyOne in ${theme.brightness}',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await EasyLocalization.ensureInitialized();
        var languages = <String, dynamic>{'ru': true, 'hu': false};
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
                        body: StatefulBuilder(
                      builder: (context, setState) => LanguageFilterSheet(
                        languages: languages,
                        onlyOne: onlyOne,
                        onChanged: (updated) =>
                            setState(() => languages = updated),
                      ),
                    )),
                  )),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Венгерский'));
        await tester.pumpAndSettle();
        expect(languages, {'ru': !onlyOne, 'hu': true});
        if (onlyOne) {
          expect(find.byType(Checkbox), findsNothing);
          expect(
              tester
                  .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
                  .groupValue,
              'hu');
        } else {
          expect(
              tester
                  .widgetList<Checkbox>(find.byType(Checkbox))
                  .map((box) => box.value),
              [!onlyOne, true]);
        }
      });
    }
  }
}
