import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:icoc/presentation/screen/home/widget/notification_card.dart';
import 'package:icoc/presentation/widget/animation_wrapper.dart';
import 'package:icoc/presentation/widget/error_text_on_screen.dart';
import 'package:icoc/presentation/widget/loading.dart';
import 'package:icoc/presentation/widget/section_title.dart';

class NotificationsScreen extends StatefulWidget {
  NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    FirebaseAnalytics.instance
        .logScreenView(screenName: 'Notifications screen');
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: SectionTitle('Notifications'.tr()),
        centerTitle: true,
      ),
      body: SafeArea(
        child: BlocBuilder<NotificationsBloc, NotificationsState>(
          builder: (context, state) {
            return state.when(
              initial: () => const SizedBox.shrink(),
              loading: () => const Loading(),
              success: (notifications) {
                final items = notifications
                    .where((item) => item.notifications.isNotEmpty)
                    .toList();
                if (items.isEmpty)
                  return Center(child: Text('There is nothing here yet!'.tr()));
                return Column(children: [
                  if (items.any((item) => !item.isRead))
                    Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          icon: const Icon(Icons.done_all),
                          onPressed: () => _markAsRead(),
                          label: Text('mark_all_read'.tr()),
                        )),
                  Expanded(
                      child: ListView.separated(
                    cacheExtent: 0,
                    itemCount: items.length,
                    itemBuilder: (_, index) => AnimationWrapper(
                      child: NotificationCard(
                        notification: items[index],
                        onMarkAsRead: (id) => _markAsRead(id: id),
                      ),
                    ),
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 51, endIndent: 16),
                  )),
                ]);
              },
              error: (message) => ErrorTextOnScreen(
                  message: message,
                  retry: () => getIt<NotificationsBloc>()
                      .add(const NotificationsEvent.listRequested())),
            );
          },
        ),
      ),
    );
  }

  void _markAsRead({String? id}) {
    getIt<NotificationsBloc>().add(NotificationsEvent.markAsReadRequested(
      id: id,
    ));
  }
}
