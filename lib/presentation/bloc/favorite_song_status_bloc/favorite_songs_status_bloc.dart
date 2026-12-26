import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:icoc/core/errors/failures.dart';
import 'package:icoc/domain/repository/songs_repository.dart';
import 'package:icoc/presentation/bloc/favorite_songs_list_bloc/favorite_songs_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:injectable/injectable.dart';

part 'favorite_songs_status_event.dart';
part 'favorite_songs_status_state.dart';
part 'favorite_songs_status_bloc.freezed.dart';

@singleton
class FavoriteSongStatusBloc
    extends Bloc<FavoriteSongStatusEvent, FavoriteSongStatusState> {
  final SongsRepository songsRepositoryImpl;

  final FavoriteSongsListBloc _favorites;
  int _revision = 0;

  FavoriteSongStatusBloc(this.songsRepositoryImpl, this._favorites)
      : super(const FavoriteSongStatusState.initial()) {
    on<FavoriteSongStatusEvent>((event, emit) async {
      await event.map(
        statusRequested: (e) => _onFavoriteSongStatusRequested(e, emit),
        setStatusRequested: (e) => _onSetFavoriteSongStatusRequested(e, emit),
      );
    });
  }

  Future<void> _onFavoriteSongStatusRequested(
    FavoriteSongStatusRequested event,
    Emitter<FavoriteSongStatusState> emit,
  ) async {
    final revision = ++_revision;
    emit(const FavoriteSongStatusState.loading());
    final Either<Failure, bool> result =
        await songsRepositoryImpl.getFavoriteSongStatus(event.id);
    if (revision != _revision) return;
    return result.fold(
      (failure) => emit(FavoriteSongStatusState.error(
          message: failure.toUserFriendlyMessage())),
      (isFavorite) => emit(FavoriteSongStatusState.success(
          id: event.id, isFavorite: isFavorite)),
    );
  }

  Future<void> _onSetFavoriteSongStatusRequested(
    SetFavoriteSongStatusRequested event,
    Emitter<FavoriteSongStatusState> emit,
  ) async {
    final revision = ++_revision;
    emit(const FavoriteSongStatusState.loading());
    final failure = await saveFavorite(event.id, event.isFavorite);
    if (revision != _revision) return;
    if (failure != null) {
      emit(FavoriteSongStatusState.error(
          message: failure.toUserFriendlyMessage()));
      return;
    }
    emit(FavoriteSongStatusState.success(
        id: event.id, isFavorite: event.isFavorite));
  }

  Future<Failure?> saveFavorite(int id, bool isFavorite) async {
    final result = await songsRepositoryImpl.setFavoriteSong(id, isFavorite);
    final failure = result.fold<Failure?>(
      (failure) => failure,
      (saved) => saved ? null : const Failure.internal(),
    );
    if (failure == null) {
      _favorites.add(const FavoriteSongsEvent.getRequested());
    }
    return failure;
  }
}
