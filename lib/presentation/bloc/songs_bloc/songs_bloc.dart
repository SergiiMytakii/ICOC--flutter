import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/errors/failures.dart';
import 'package:icoc/core/helpers/filter_songs_halper.dart';
import 'package:icoc/core/helpers/order_song_helper.dart';
import 'package:icoc/core/user_state/new_items_local_store.dart';
import 'package:icoc/domain/model/songs/song_model.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/domain/repository/songs_repository.dart';
import 'package:icoc/main.dart';
import 'package:injectable/injectable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'songs_event.dart';
part 'songs_state.dart';
part 'songs_bloc.freezed.dart';

@singleton
class SongsBloc extends Bloc<SongsEvent, SongsState> {
  SongsBloc(
    this.songsRepositoryImpl,
    this.songsUserLanguagesHandler,
    this._newItemsStore,
  ) : super(const SongsState.initial()) {
    on<SongsEvent>((event, emit) async {
      await event.map(
        songsRequested: (e) => _onSongsRequested(e, emit),
        searchByNumber: (e) => _onSearchByNumber(e, emit),
        searchByText: (e) => _onSearchByText(e, emit),
        clearSearch: (e) => _onClearSearch(e, emit),
        screenOpened: (e) => _onScreenOpened(emit),
        songOpened: (e) => _onSongOpened(e.songId, emit),
      );
    });
  }

  final SongsRepository songsRepositoryImpl;
  final SongsUserLanguagesHandler songsUserLanguagesHandler;
  final NewItemsLocalStore _newItemsStore;
  List<SongModel> allSongs = [];
  List<SongModel> rawSongs = [];
  String? _number;
  String? _text;
  int _catalogRevision = 0;
  int _searchRevision = 0;
  bool _loadingCatalog = false;
  Future<Either<Failure, bool>>? _indexing;
  bool get searching => _number != null || _text != null;

  Future<void> _onSongsRequested(
    _SongsRequested event,
    Emitter<SongsState> emit,
  ) async {
    final revision = ++_catalogRevision;
    _loadingCatalog = true;
    ++_searchRevision;
    emit(const SongsState.loading());
    final result = await songsRepositoryImpl.getSongs();
    if (revision != _catalogRevision) return;
    await result.fold<Future<void>>(
      (failure) async {
        _loadingCatalog = false;
        emit(SongsState.error(failure.toUserFriendlyMessage()));
      },
      (songs) async {
        await updateStoredLanguages(songs, songsUserLanguagesHandler);
        final filtered =
            await filterSongsByLang(songs, songsUserLanguagesHandler);
        final ordered = await orderSongs(filtered, songsUserLanguagesHandler);
        if (revision != _catalogRevision) return;
        _loadingCatalog = false;
        rawSongs = songs;
        allSongs = ordered;
        if (ordered.isEmpty) {
          emit(const SongsState.empty());
          return;
        }
        _indexing = songsRepositoryImpl.insertAllSongsToLocalTable(ordered);
        if (_text != null) {
          await _searchText(_text!, emit);
          return;
        }
        final newIds =
            _newItemsStore.computeNewSongIds(ordered.map((s) => s.id).toSet());
        emit(SongsState.success(
            songs: _matchingNumbers(),
            unreadCount: newIds.length,
            newSongIds: newIds));
      },
    );
  }

  List<SongModel> _matchingNumbers() => _number == null
      ? allSongs
      : allSongs.where((song) => song.id.toString() == _number).toList();

  Future<void> _onSearchByNumber(
      _SearchSongByNumber event, Emitter<SongsState> emit) async {
    _text = null;
    _number = event.query.trim();
    ++_searchRevision;
    if (_loadingCatalog) return;
    if (allSongs.isEmpty) {
      add(const SongsEvent.songsRequested());
      return;
    }
    emit(SongsState.success(
        songs: _matchingNumbers(),
        newSongIds:
            state.whenOrNull(success: (_, __, ids) => ids) ?? const {}));
  }

  Future<void> _onClearSearch(
      _SearchSongClear event, Emitter<SongsState> emit) async {
    _text = _number = null;
    ++_searchRevision;
    if (_loadingCatalog) return;
    if (allSongs.isEmpty) {
      add(const SongsEvent.songsRequested());
    } else {
      emit(SongsState.success(
          songs: allSongs,
          newSongIds:
              state.whenOrNull(success: (_, __, ids) => ids) ?? const {}));
    }
  }

  Future<void> _onSearchByText(
      _SearchSongByText event, Emitter<SongsState> emit) async {
    _number = null;
    _text = event.query.trim();
    if (_loadingCatalog) return;
    if (allSongs.isEmpty) {
      add(const SongsEvent.songsRequested());
      return;
    }
    await _searchText(_text!, emit);
  }

  Future<void> _searchText(String query, Emitter<SongsState> emit) async {
    final revision = ++_searchRevision;
    emit(const SongsState.loading());
    final indexed = await _indexing;
    if (revision != _searchRevision) return;
    if (indexed != null && !indexed.getOrElse(() => false)) {
      emit(SongsState.error(const Failure.internal().toUserFriendlyMessage()));
      return;
    }
    final result = await songsRepositoryImpl.getSearchResult(query);
    if (revision != _searchRevision) return;
    result.fold(
      (failure) => emit(SongsState.error(failure.toUserFriendlyMessage())),
      (matches) => emit(SongsState.searchSuccess(matches)),
    );
  }

  Future<void> _onSongOpened(int songId, Emitter<SongsState> emit) async {
    final loadedState = state.maybeMap(
      success: (s) => s,
      orElse: () => null,
    );
    if (loadedState == null) return;
    if (!loadedState.newSongIds.contains(songId)) return;

    final updatedNewIds = Set<int>.from(loadedState.newSongIds)..remove(songId);
    final known = _newItemsStore.getKnownSongIds()..add(songId);
    await _newItemsStore.saveKnownSongIds(known);
    if (!identical(loadedState, state)) return;
    emit(loadedState.copyWith(
      unreadCount: updatedNewIds.length,
      newSongIds: updatedNewIds,
    ));
  }

  Future<void> _onScreenOpened(Emitter<SongsState> emit) async {
    final loadedState = state.maybeMap(
      success: (s) => s,
      orElse: () => null,
    );
    if (loadedState == null) return;

    // Search results and language filters expose only part of the catalog.
    final known = _newItemsStore.getKnownSongIds()
      ..addAll(loadedState.songs.map((song) => song.id));
    await _newItemsStore.saveKnownSongIds(known);

    if (!identical(loadedState, state) || loadedState.unreadCount == 0) return;
    emit(loadedState.copyWith(unreadCount: 0));
  }
}

Future<void> updateStoredLanguages(List<SongModel> songs,
    SongsUserLanguagesHandler songsUserLanguagesHandler) async {
  final List<Languages> allLangsFromSongs = findAllLangs(songs);

  for (final lang in allLangsFromSongs) {
    if (!songsUserLanguagesHandler.languages.containsKey(lang.name)) {
      await songsUserLanguagesHandler.addLanguage(
          lang.name, lang.name == locale);
    }
  }
}

List<Languages> findAllLangs(List<SongModel> songs) {
  final Set<Languages> allLangs = {};

  for (final song in songs) {
    allLangs.addAll(song.getAllLangs());
  }
  return allLangs.toList();
}
