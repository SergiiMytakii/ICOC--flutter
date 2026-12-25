import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart' show churchContactsUrl;
import 'package:icoc/core/routes/app_router.dart';
import 'package:icoc/presentation/bloc/home_menu_cubit.dart';
import 'package:icoc/presentation/screen/webview/webview_screen.dart';

void main() {
  test('missing or malformed fields preserve defaults and independent flags',
      () async {
    final docs = StreamController<Map<String, dynamic>?>(sync: true);
    final menu = HomeMenuCubit(docs.stream);
    addTearDown(docs.close);
    addTearDown(menu.close);
    docs.add(null);
    expect(menu.state.showContacts, isTrue);
    expect(menu.state.showComics, isTrue);
    docs.add({
      'comics': {'url': 'javascript:alert(1)', 'language': 4},
      'churchContacts': {'visible': false, 'url': 'not a URL'},
    });
    expect(menu.state.comicsUrl('ru'), 'https://lumencomics.art/#library/ru');
    expect(menu.state.showComics, isTrue);
    expect(menu.state.showContacts, isFalse);
    expect(menu.state.contactsUrl, const HomeMenuSettings().contactsUrl);
    docs.addError(StateError('connection lost'));
    expect(menu.state.showContacts, isFalse);
  });

  testWidgets('menu routes open the configured pages and comics language',
      (tester) async {
    final documents = StreamController<Map<String, dynamic>?>(sync: true);
    final menu = HomeMenuCubit(documents.stream);
    addTearDown(documents.close);
    addTearDown(menu.close);
    await tester.pumpWidget(BlocProvider.value(
        value: menu,
        child: Localizations(
            locale: const Locale('ru'),
            delegates: [DefaultWidgetsLocalizations.delegate],
            child: const SizedBox())));
    WebViewScreen open(String path) {
      final matches = router.configuration.findMatch(Uri.parse(path));
      final match = matches.last;
      return match.route.builder!(
          tester.element(find.byType(SizedBox)),
          match.buildState(router.configuration, matches,
              metadata: const {})) as WebViewScreen;
    }

    documents.add(null);
    expect(open('/church-contacts').url, churchContactsUrl);
    expect(open('/church-contacts').initialLanguage, 'ru');
    expect(open('/comics').initialLanguage, 'ru');

    documents.add({
      'comics': {
        'url': 'https://example.org/books?locale={lang}',
        'language': 'en'
      },
      'churchContacts': {'url': 'https://example.org/map#locations'},
    });
    expect(open('/comics').url, 'https://example.org/books?locale=en');
    expect(open('/comics').initialLanguage, 'en');
    expect(open('/church-contacts').initialLanguage, 'ru');
    expect(open('/church-contacts').url, 'https://example.org/map#locations');

    documents.add({
      'comics': {'url': 'https://example.org/{lang}'}
    });
    expect(open('/comics').url, 'https://example.org/ru');

    documents.add({
      'comics': {'url': 'https://example.org/catalog', 'language': 'en'}
    });
    expect(open('/comics').url, 'https://example.org/catalog');
    expect(open('/comics').initialLanguage, 'ru');

    documents.add(null);
    await tester.pumpWidget(BlocProvider.value(
        value: menu,
        child: Localizations(
            locale: const Locale('uk'),
            delegates: [DefaultWidgetsLocalizations.delegate],
            child: const SizedBox())));
    expect(open('/church-contacts').initialLanguage, 'uk');
    expect(open('/comics').initialLanguage, 'uk');
    expect(open('/comics').url, 'https://lumencomics.art/#library/uk');
  });
}
