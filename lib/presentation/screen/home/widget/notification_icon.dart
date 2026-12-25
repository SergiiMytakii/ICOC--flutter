import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/domain/model/notifications/notifications_model.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/core/routes/app_routes.dart';

class NotificationIcon extends StatelessWidget {
  NotificationIcon({super.key});

  int countUnreadNotifications(List<NotificationsModel> notifications) {
    return notifications
        .where((notification) => notification.isRead == false)
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        final unread = state.maybeWhen(
          success: countUnreadNotifications,
          orElse: () => 0,
        );
        return IconButton(
          tooltip: 'Notifications'.tr(),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: const Color(0xFFCF374F),
            textColor: Colors.white,
            label: Text('$unread'),
            child: const Icon(
              Icons.messenger_outline,
              color: Colors.white,
              size: 30,
            ),
          ),
          onPressed: () => context.go('/$NOTIFICATIONS_SCREEN'),
        );
      },
    );
  }
}
