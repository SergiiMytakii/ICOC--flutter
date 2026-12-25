import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/errors/failures.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/core/user_state/new_items_local_store.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/bible_study/bible_study.dart';
import 'package:icoc/domain/repository/bible_study_repository.dart';
import 'package:icoc/main.dart' as app;
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';

class _Cache extends Fake implements LocalCache {
  final maps = <String, Map<String, dynamic>>{};

  @override
  Map<String, dynamic>? getMap(String key) => maps[key];

  @override
  Future<void> saveMap(String key, Map<String, dynamic> value) async {
    maps[key] = Map.of(value);
  }

  @override
  List<String>? getList(String key) => null;

  @override
  Future<void> saveList(String key, List<String> value) async {}
}

class _Studies extends Fake implements BibleStudyRepository {
  @override
  Future<Either<Failure, List<BibleStudy>>> getBibleStudyList() async => Right([
        for (final lang in [Languages.fr, Languages.en, Languages.de])
          BibleStudy.defaultBibleStudy.copyWith(id: lang.index, lang: lang),
      ]);
}

void main() {
  test('Bible study uses the interface language only as a default', () async {
    final previous = app.locale;
    addTearDown(() => app.locale = previous);
    app.locale = 'en';
    final cache = _Cache();
    final handler = BibleStudyUserLanguagesHandler(cache);
    final bloc = BibleStudyBloc(_Studies(), handler, NewItemsLocalStore(cache));
    addTearDown(bloc.close);

    Future<Set<Languages>> reload() async {
      final result =
          bloc.stream.firstWhere((s) => s is! BibleStudyLoadingState);
      bloc.add(const BibleStudyEvent.listRequested());
      final state = await result as GetBibleStudyListSuccessState;
      return state.topics.map((topic) => topic.lang).toSet();
    }

    expect(await reload(), {Languages.en});
    await handler.saveAllLanguages({'en': false, 'fr': true, 'de': false});
    expect(await reload(), {Languages.fr});
    expect(BibleStudyUserLanguagesHandler(cache).getActiveLanguages(), {'fr'});

    await handler.saveAllLanguages({'en': false, 'fr': true, 'de': true});
    expect(await reload(), {Languages.fr, Languages.de});

    app.locale = 'ru';
    await handler.saveAllLanguages({'ru': true});
    expect(await reload(), {Languages.fr});
  });
}
