import 'dart:ui' as ui;

import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/main.dart';
import 'package:injectable/injectable.dart';

abstract class UserLanguagesHandler {
  final LocalCache _localCache;
  Map<String, dynamic> languages = {};

  UserLanguagesHandler(this._localCache);
  Future<void> addLanguage(String lang, bool isActive) async {
    languages[lang] = isActive;
  }

  Future<void> updateLanguage(String lang, bool isActive) async {
    languages[lang] = isActive;
  }

  bool containsLang(String lang) => languages.containsKey(lang);
  String get firstActiveLang => languages.entries
      .firstWhere(
        (element) => element.value,
        orElse: () => MapEntry(locale, true),
      )
      .key;
  Set<String> getActiveLanguages() => languages.entries
      .where((entry) => entry.value)
      .map((entry) => entry.key)
      .toSet();

  Future<void> saveAllLanguages(Map<String, dynamic> updatedLanguages) async {
    languages = updatedLanguages;
  }
}

abstract class CatalogLanguages extends UserLanguagesHandler {
  final String _key;
  late Map<String, dynamic> _preferences;
  Map<String, dynamic> get preferences => Map.unmodifiable(_preferences);

  CatalogLanguages(LocalCache cache, this._key) : super(cache) {
    _preferences = cache.getMap(_key) ?? {};
    languages = Map.of(_preferences);
  }

  /// A partial catalog can change what we display, not what the user chose.
  Future<List<T>> filterCatalog<T>(
    List<T> items,
    String Function(T) languageOf,
  ) async {
    final available = {
      for (final code in items.map(languageOf))
        code: _preferences[code] == true,
    };
    if (available.isNotEmpty && !available.containsValue(true)) {
      available[available.containsKey(locale) ? locale : available.keys.first] =
          true;
    }
    languages = Map<String, dynamic>.of(available);
    if (available.isNotEmpty && !_preferences.containsValue(true)) {
      await saveAllLanguages(languages);
    }
    final visible =
        items.where((item) => available[languageOf(item)] == true).toList();
    visible.sort((a, b) {
      final left = languageOf(a);
      final right = languageOf(b);
      if (left == right) return 0;
      if (left == locale) return -1;
      if (right == locale) return 1;
      return left.compareTo(right);
    });
    return visible;
  }

  @override
  Future<void> saveAllLanguages(Map<String, dynamic> updatedLanguages) {
    languages = Map.of(updatedLanguages);
    return _savePreferences(languages);
  }

  // The filter can only change the languages currently on screen.
  Future<void> saveVisibleLanguages(Map<String, dynamic> visible) {
    languages = Map.of(visible);
    return _savePreferences({..._preferences, ...languages});
  }

  Future<void> _savePreferences(Map<String, dynamic> selection) {
    _preferences = Map.of(selection);
    return _localCache.saveMap(_key, _preferences);
  }

  @override
  Future<void> addLanguage(String lang, bool isActive) =>
      saveVisibleLanguages({...languages, lang: isActive});

  @override
  Future<void> updateLanguage(String lang, bool isActive) =>
      addLanguage(lang, isActive);
}

@dev
@prod
@singleton
class BibleStudyUserLanguagesHandler extends CatalogLanguages {
  BibleStudyUserLanguagesHandler(LocalCache cache)
      : super(cache, StorageKeys.bibleStudyLanguages);
}

@dev
@prod
@singleton
class VideosUserLanguagesHandler extends CatalogLanguages {
  VideosUserLanguagesHandler(LocalCache cache)
      : super(cache, StorageKeys.videosAllLanguages);
}

@dev
@prod
@singleton
class QandAUserLanguagesHandler extends UserLanguagesHandler {
  QandAUserLanguagesHandler(super._localCache) {
    final cachedLanguages = _localCache.getMap(StorageKeys.qAndALanguages);
    if (cachedLanguages == null || cachedLanguages.isEmpty) {
      if (languages.containsKey(locale)) {
        languages[locale] = true;
      } else if (languages.isNotEmpty) {
        languages[languages.keys.first] = true;
      }
    } else {
      languages.addAll(cachedLanguages);
    }
  }

  @override
  Future<void> addLanguage(String lang, bool isActive) async {
    super.addLanguage(lang, isActive);
    _localCache.saveMap(StorageKeys.qAndALanguages, languages);
  }

  @override
  Future<void> updateLanguage(String lang, bool isActive) async {
    super.updateLanguage(lang, isActive);
    _localCache.saveMap(StorageKeys.qAndALanguages, languages);
  }

  @override
  Future<void> saveAllLanguages(Map<String, dynamic> updatedLanguages) async {
    super.saveAllLanguages(updatedLanguages);
    await _localCache.saveMap(StorageKeys.qAndALanguages, updatedLanguages);
  }
}

@dev
@prod
@singleton
class SongsUserLanguagesHandler extends UserLanguagesHandler {
  SongsUserLanguagesHandler(super._localCache) {
    final cachedLanguages = _localCache.getMap(StorageKeys.allSongsLanguages);
    if (cachedLanguages == null || cachedLanguages.isEmpty) {
      languages =
          Map.from(languagesCodes).map((key, value) => MapEntry(key, false));
      if (languages.containsKey(locale)) {
        languages[locale] = true;
      } else if (languages.isNotEmpty) {
        languages[languages.keys.first] = true;
      }
    } else {
      languages.addAll(cachedLanguages);
    }
  }

  @override
  Future<void> addLanguage(String lang, bool isActive) async {
    super.addLanguage(lang, isActive);
    await _localCache.saveMap(StorageKeys.allSongsLanguages, languages);
  }

  @override
  Future<void> updateLanguage(String lang, bool isActive) async {
    super.updateLanguage(lang, isActive);
    _localCache.saveMap(StorageKeys.allSongsLanguages, languages);
  }

  @override
  Future<void> saveAllLanguages(Map<String, dynamic> updatedLanguages) async {
    super.saveAllLanguages(updatedLanguages);
    await _localCache.saveMap(StorageKeys.allSongsLanguages, languages);
  }

  String get primaryLang {
    final preferred = _localCache.getString(StorageKeys.primaryLang) ?? locale;
    return languages[preferred] == true ? preferred : firstActiveLang;
  }

  Future<void> updatePrimaryLanguage(
    String lang,
  ) async {
    await _localCache.saveString(StorageKeys.primaryLang, lang);
  }

  bool get isOneActiveLang =>
      languages.entries.toList().where((entry) => entry.value).length == 1;
}

@dev
@prod
@singleton
class InsightsUserLanguagesHandler extends UserLanguagesHandler {
  InsightsUserLanguagesHandler(super._localCache) {
    final cachedLanguages = _localCache.getMap(StorageKeys.insightsLanguages);
    if (cachedLanguages == null || cachedLanguages.isEmpty) {
      languages = <String, dynamic>{};
    } else {
      languages.addAll(cachedLanguages);
    }
  }

  Future<Map<String, dynamic>> initializeFromAvailableLanguages(
    List<String> availableLanguages,
  ) async {
    final List<String> normalizedAvailable = availableLanguages
        .map((String lang) => lang.trim())
        .where((String lang) => lang.isNotEmpty)
        .toSet()
        .toList();

    if (normalizedAvailable.isEmpty) {
      languages = <String, dynamic>{};
      await _localCache.saveMap(StorageKeys.insightsLanguages, languages);
      return languages;
    }

    final Map<String, dynamic> normalized = <String, dynamic>{
      for (final String lang in normalizedAvailable)
        lang: languages[lang] == true,
    };

    if (!normalized.values.any((dynamic value) => value == true)) {
      final String fallbackLang = _pickDefaultLanguage(normalizedAvailable);
      normalized[fallbackLang] = true;
    }

    languages = normalized;
    await _localCache.saveMap(StorageKeys.insightsLanguages, normalized);
    return normalized;
  }

  Future<void> ensureLanguageEnabled(String lang) async {
    if (lang.isEmpty) {
      return;
    }
    final Map<String, dynamic> next = Map<String, dynamic>.from(languages);
    next[lang] = true;
    languages = next;
    await _localCache.saveMap(StorageKeys.insightsLanguages, next);
  }

  String _pickDefaultLanguage(List<String> availableLanguages) {
    final String appLocale = locale;
    final String deviceLocale =
        ui.PlatformDispatcher.instance.locale.languageCode;

    if (availableLanguages.contains(appLocale)) {
      return appLocale;
    }
    if (deviceLocale != appLocale &&
        availableLanguages.contains(deviceLocale)) {
      return deviceLocale;
    }
    return availableLanguages.first;
  }

  @override
  Future<void> addLanguage(String lang, bool isActive) async {
    super.addLanguage(lang, isActive);
    _localCache.saveMap(StorageKeys.insightsLanguages, languages);
  }

  @override
  Future<void> updateLanguage(String lang, bool isActive) async {
    super.updateLanguage(lang, isActive);
    _localCache.saveMap(StorageKeys.insightsLanguages, languages);
  }

  @override
  Future<void> saveAllLanguages(Map<String, dynamic> updatedLanguages) async {
    super.saveAllLanguages(updatedLanguages);
    await _localCache.saveMap(StorageKeys.insightsLanguages, updatedLanguages);
  }
}
