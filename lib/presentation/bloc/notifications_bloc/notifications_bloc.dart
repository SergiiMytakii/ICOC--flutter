import 'package:bloc/bloc.dart';
import 'package:dartz/dartz.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/domain/data_sources/local/local_cache.dart';
import 'package:icoc/core/helpers/error_logger.dart';
import 'package:icoc/domain/model/notifications/notifications_model.dart';
import 'package:icoc/domain/repository/notifications_repository.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/main.dart';
import 'package:injectable/injectable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:icoc/core/errors/failures.dart';

part 'notifications_event.dart';
part 'notifications_state.dart';
part 'notifications_bloc.freezed.dart';

@singleton
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  final NotificationsRepository notificationsRepository;

  NotificationsBloc(this.notificationsRepository)
      : super(const NotificationsState.initial()) {
    on<NotificationsListRequested>(_onNotificationsListRequested);
    on<NotificationMarkAsReadRequested>(_onNotificationMarkAsReadRequested);
  }
  List<NotificationsModel> notifications = [];
  Future<void> _onNotificationsListRequested(
    NotificationsListRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    emit(const NotificationsState.loading());
    final Either<Failure, List<NotificationsModel>> result =
        await notificationsRepository.getNotifications();
    return result.fold(
      (failure) =>
          emit(NotificationsState.error(failure.toUserFriendlyMessage())),
      (allNotifications) async {
        final List<NotificationsModel> filteredNotifications =
            filterNotificationsByLang(allNotifications.reversed.toList());
        notifications = checkAndMarkWhatIsRead(filteredNotifications);
        emit(NotificationsState.success(notifications));
      },
    );
  }

  Future<void> _onNotificationMarkAsReadRequested(
    NotificationMarkAsReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      final cache = getIt<LocalCache>();
      final read = {...?cache.getList(StorageKeys.notifications)};
      for (final item in notifications) {
        if (event.id == null || item.id == event.id) read.add(item.id);
      }
      await cache.saveList(StorageKeys.notifications, read.toList());
      notifications = checkAndMarkWhatIsRead(notifications);
      emit(NotificationsState.success(notifications));
    } catch (error, stackTrace) {
      logError(error, stackTrace);
      emit(NotificationsState.error(
          const Failure.unknown().toUserFriendlyMessage()));
    }
  }
}

List<NotificationsModel> filterNotificationsByLang(
    List<NotificationsModel> notifications) {
  final List<NotificationsModel> filteredNotifications = [];

  for (final notification in notifications) {
    final versions = notification.notifications;
    final translated = versions.where((item) => item.lang == locale).toList();
    if (translated.isEmpty) {
      final english = versions.where((item) => item.lang == 'en').firstOrNull;
      if (english == null) continue;
      translated.add(english);
    }
    filteredNotifications.add(notification.copyWith(notifications: translated));
  }

  return filteredNotifications;
}

List<NotificationsModel> checkAndMarkWhatIsRead(
    List<NotificationsModel> notifications) {
  final List<String> isRead =
      getIt<LocalCache>().getList(StorageKeys.notifications) ?? [];
  if (isRead.isNotEmpty) {
    return notifications.map((notification) {
      if (isRead.contains(notification.id)) {
        return notification.copyWith(isRead: true);
      }
      return notification;
    }).toList();
  }
  return notifications;
}
