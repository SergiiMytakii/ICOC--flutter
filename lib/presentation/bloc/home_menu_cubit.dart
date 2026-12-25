import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/core/constants.dart' show churchContactsUrl, comicsHost;

class HomeMenuSettings {
  const HomeMenuSettings({
    this.showComics = true,
    this.showContacts = true,
    this.contactsUrl = churchContactsUrl,
    this.comicsTemplate = 'https://$comicsHost/#library/{lang}',
    this.comicsLanguage = 'auto',
  });

  final bool showComics;
  final bool showContacts;
  final String contactsUrl;
  final String comicsTemplate;
  final String comicsLanguage;

  String comicsLanguageFor(String appLanguage) =>
      comicsLanguage == 'auto' || !comicsTemplate.contains('{lang}')
          ? appLanguage
          : comicsLanguage;

  String comicsUrl(String appLanguage) =>
      comicsTemplate.replaceAll('{lang}', comicsLanguageFor(appLanguage));

  factory HomeMenuSettings.fromDocument(Map<String, dynamic>? data) {
    final comics = data?['comics'];
    final contacts = data?['churchContacts'];
    final language = comics is Map ? comics['language'] : null;
    const defaults = HomeMenuSettings();
    return HomeMenuSettings(
      showComics: comics is! Map || comics['visible'] != false,
      showContacts: contacts is! Map || contacts['visible'] != false,
      contactsUrl: _url(contacts, defaults.contactsUrl),
      comicsTemplate: _url(comics, defaults.comicsTemplate, template: true),
      comicsLanguage: language == 'en' || language == 'ru' ? language : 'auto',
    );
  }

  static String _url(Object? item, String fallback, {bool template = false}) {
    final value = item is Map ? item['url'] : null;
    if (value is! String) return fallback;
    final url = value.trim();
    final resolved = template ? url.replaceAll('{lang}', 'en') : url;
    final uri = Uri.tryParse(resolved);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        RegExp(r'[\s{}\\]').hasMatch(resolved)) {
      return fallback;
    }
    return url;
  }
}

class HomeMenuCubit extends Cubit<HomeMenuSettings> {
  HomeMenuCubit(Stream<Map<String, dynamic>?> documents)
      : super(const HomeMenuSettings(showComics: false, showContacts: false)) {
    _subscription = documents.map(HomeMenuSettings.fromDocument).listen(
      (settings) {
        _hasSnapshot = true;
        emit(settings);
      },
      onError: (Object error, StackTrace stack) {
        if (!isClosed && !_hasSnapshot) emit(const HomeMenuSettings());
      },
    );
  }

  late final StreamSubscription<HomeMenuSettings> _subscription;
  bool _hasSnapshot = false;

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
