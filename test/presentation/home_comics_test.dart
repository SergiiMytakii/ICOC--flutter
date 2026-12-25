import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/presentation/bloc/home_menu_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/routes/app_router.dart';
import 'package:icoc/presentation/screen/home/widget/menu_items.dart';
import 'package:icoc/presentation/screen/webview/webview_screen.dart';

void main() {
  for (final language in ['ru', 'en']) {
    testWidgets('Comics on the globe opens the Lumen catalog in $language', (
      tester,
    ) async {
      final items = HomeScreenMenuItems.items();
      final comics = items.where((item) => item.title == 'Comics');
      expect(comics, hasLength(1));

      final matches = router.configuration.findMatch(
        Uri.parse('/${comics.single.routeName}'),
      );
      expect(matches.error, isNull);
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => HomeMenuCubit(Stream.value(null)),
          child: Localizations(
            locale: Locale(language),
            delegates: const [DefaultWidgetsLocalizations.delegate],
            child: const SizedBox(),
          ),
        ),
      );
      final match = matches.last;
      final screen = match.route.builder!(
        tester.element(find.byType(SizedBox)),
        match.buildState(router.configuration, matches, metadata: const {}),
      );

      expect(screen, isA<WebViewScreen>());
      expect(
        (screen as WebViewScreen).url,
        'https://lumencomics.art/#library/$language',
      );
      expect(screen.titleKey, comics.single.title);
    });
  }
}
