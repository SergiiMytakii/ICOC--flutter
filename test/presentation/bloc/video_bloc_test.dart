import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/errors/failures.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/domain/model/playlist/playlist.dart';
import 'package:icoc/domain/repository/video_repository.dart';
import 'package:icoc/main.dart' as app;
import 'package:icoc/presentation/bloc/video_bloc/video_bloc.dart';

class _Cache extends Fake implements LocalCache {
  Map<String, dynamic>? stored;
  @override
  Map<String, dynamic>? getMap(String key) => stored;
  @override
  Future<void> saveMap(String key, Map<String, dynamic> value) async {
    stored = Map.of(value);
  }
}

class _Videos extends Fake implements VideoRepository {
  @override
  Future<Either<Failure, List<Playlist>>> getVideoList() async => Right([
        for (final lang in [Languages.fr, Languages.en, Languages.de])
          Playlist(
              id: lang.index,
              title: lang.name,
              lang: lang,
              description: '',
              playlistId: lang.name),
      ]);
}

void main() {
  test('video reload respects multiple selections with interface language off',
      () async {
    final previous = app.locale;
    addTearDown(() => app.locale = previous);
    app.locale = 'en';
    final cache = _Cache();
    final handler = VideosUserLanguagesHandler(cache);
    final bloc = VideoBloc(_Videos(), handler);
    addTearDown(bloc.close);

    Future<Set<Languages>> reload() async {
      final result =
          bloc.stream.firstWhere((state) => state is GetVideoListSuccessState);
      bloc.add(const VideoEvent.listRequested());
      return (await result as GetVideoListSuccessState)
          .topics
          .map((item) => item.lang)
          .toSet();
    }

    expect(await reload(), {Languages.en});
    await handler.saveAllLanguages({'en': false, 'fr': true, 'de': true});
    expect(await reload(), {Languages.fr, Languages.de});
    expect(
        VideosUserLanguagesHandler(cache).getActiveLanguages(), {'fr', 'de'});
  });
}
