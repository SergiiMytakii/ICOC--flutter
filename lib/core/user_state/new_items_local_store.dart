import 'package:injectable/injectable.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';

@singleton
class NewItemsLocalStore {
  NewItemsLocalStore(this._localCache);

  final LocalCache _localCache;

  // ─── Insights ────────────────────────────────────────────────

  Set<String> getKnownPostIds() {
    return (_localCache.getList(StorageKeys.insightsLastKnownPostIds) ??
            <String>[])
        .toSet();
  }

  Future<void> saveKnownPostIds(Set<String> ids) async {
    await _localCache.saveList(
      StorageKeys.insightsLastKnownPostIds,
      ids.toList()..sort(),
    );
  }

  Set<String> computeNewPostIds(Set<String> currentIds) {
    final known = getKnownPostIds();
    if (known.isEmpty) {
      saveKnownPostIds(currentIds);
      return <String>{};
    }
    return currentIds.difference(known);
  }

  // ─── Songs ────────────────────────────────────────────────────

  Set<int> _knownIds(String key) =>
      (_localCache.getList(key) ?? const <String>[])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

  // A filtered view can establish that an item was seen, never that it
  // disappeared from the entire catalog.
  Future<void> _remember(String key, Iterable<int> visible) async {
    final ids = _knownIds(key);
    final previousCount = ids.length;
    ids.addAll(visible);
    if (ids.length == previousCount) return;
    await _localCache.saveList(key, ids.map((id) => '$id').toList()..sort());
  }

  Set<int> getKnownSongIds() => _knownIds(StorageKeys.songsLastKnownIds);

  Future<void> rememberSongs(Iterable<int> ids) =>
      _remember(StorageKeys.songsLastKnownIds, ids);

  Set<int> computeNewSongIds(Set<int> currentIds) {
    final known = getKnownSongIds();
    if (known.isEmpty) {
      rememberSongs(currentIds);
      return <int>{};
    }
    return currentIds.difference(known);
  }

  // ─── Bible Study ──────────────────────────────────────────────

  Future<void> rememberTopics(Iterable<int> ids) =>
      _remember(StorageKeys.bibleStudyLastKnownTopicIds, ids);

  Future<void> rememberLessons(Iterable<int> ids) =>
      _remember(StorageKeys.bibleStudyLastKnownLessonIds, ids);

  ({Set<int> newTopicIds, Set<int> newLessonIds}) computeNewBibleStudyIds({
    required Set<int> currentTopicIds,
    required Set<int> currentLessonIds,
  }) {
    final knownTopics = _knownIds(StorageKeys.bibleStudyLastKnownTopicIds);
    final knownLessons = _knownIds(StorageKeys.bibleStudyLastKnownLessonIds);
    if (knownTopics.isEmpty && knownLessons.isEmpty) {
      rememberTopics(currentTopicIds);
      rememberLessons(currentLessonIds);
      return (newTopicIds: <int>{}, newLessonIds: <int>{});
    }
    return (
      newTopicIds: currentTopicIds.difference(knownTopics),
      newLessonIds: currentLessonIds.difference(knownLessons),
    );
  }
}
