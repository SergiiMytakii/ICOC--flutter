import 'package:icoc/presentation/widget/section_title.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/domain/model/notifications/notification_topic.dart';
import 'package:icoc/presentation/bloc/notification_settings/notification_settings_bloc.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:url_launcher/url_launcher.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  late final NotificationSettingsBloc _bloc;
  final topics = const [
    NotificationTopic.songbook,
    NotificationTopic.insights,
    NotificationTopic.biblestudy,
    NotificationTopic.video,
  ];
  bool _notificationsDenied = false;
  bool _canOpenSettings = false;
  final _settingsUri = Uri.parse('app-settings:');

  @override
  void initState() {
    super.initState();
    _bloc = NotificationSettingsBloc(getIt<PushNotificationService>())
      ..add(const NotificationSettingsEvent.loadRequested());
    _checkSystemNotificationsStatus();
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: Scaffold(
        appBar: AppBar(
          title: SectionTitle('Notifications'.tr()),
          centerTitle: true,
        ),
        body: SafeArea(child:
            BlocBuilder<NotificationSettingsBloc, NotificationSettingsState>(
          builder: (context, state) {
            return state.maybeWhen(
              loading: () => const Center(child: CircularProgressIndicator()),
              loaded: (topicStates) => ListView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                children: [
                  if (_notificationsDenied) _permissionNotice(context),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                    child: Text('notification_choose_topics'.tr(),
                        style: Theme.of(context).textTheme.bodyLarge),
                  ),
                  for (final topic in topics) ...[
                    if (topic != topics.first)
                      const Divider(height: 1, indent: 56, endIndent: 16),
                    _buildToggle(
                        context: context,
                        topic: topic,
                        enabled: !_notificationsDenied &&
                            (topicStates[topic.topic] ?? true)),
                  ],
                ],
              ),
              error: (m) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    m,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            );
          },
        )),
      ),
    );
  }

  Widget _buildToggle({
    required BuildContext context,
    required NotificationTopic topic,
    required bool enabled,
  }) {
    return ListTile(
      leading: Icon(_iconForTopic(topic)),
      title: Text(topic.labelKey.tr()),
      trailing: Switch.adaptive(
        value: enabled,
        activeTrackColor: Theme.of(context).colorScheme.primary,
        onChanged: (val) {
          if (_notificationsDenied && val) {
            _showEnableSystemDialog();
            return;
          }
          context.read<NotificationSettingsBloc>().add(
                NotificationSettingsEvent.toggleRequested(
                  topic: topic.topic,
                  enabled: val,
                ),
              );
        },
      ),
    );
  }

  IconData _iconForTopic(NotificationTopic t) {
    switch (t) {
      case NotificationTopic.songbook:
        return Icons.music_note_outlined;
      case NotificationTopic.insights:
        return Icons.lightbulb_outline;
      case NotificationTopic.biblestudy:
        return Icons.book_outlined;
      case NotificationTopic.video:
        return Icons.play_arrow_rounded;
    }
  }

  Future<void> _checkSystemNotificationsStatus() async {
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    final denied = settings.authorizationStatus == AuthorizationStatus.denied;
    if (!mounted || !denied) return;
    setState(() => _notificationsDenied = true);
    final canOpen = await canLaunchUrl(_settingsUri);
    if (mounted && canOpen) setState(() => _canOpenSettings = true);
  }

  Widget _permissionNotice(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.notifications_off_outlined,
              color: theme.colorScheme.error),
          const SizedBox(width: 10),
          Expanded(
              child: Text('notifications_off'.tr(),
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600))),
        ]),
        if (_canOpenSettings)
          TextButton(
              onPressed: _openSystemSettings,
              child: Text('push_permission_reminder_open_settings'.tr()))
        else ...[
          const SizedBox(height: 8),
          Text('notifications_system_path'.tr(),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
      ]),
    );
  }

  Future<void> _openSystemSettings() =>
      launchUrl(_settingsUri, mode: LaunchMode.externalApplication);

  void _showEnableSystemDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('notifications_off'.tr()),
        content: Text('notifications_system_path'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(_canOpenSettings
                ? MaterialLocalizations.of(ctx).cancelButtonLabel
                : MaterialLocalizations.of(ctx).okButtonLabel),
          ),
          if (_canOpenSettings)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _openSystemSettings();
              },
              child: Text('push_permission_reminder_open_settings'.tr()),
            ),
        ],
      ),
    );
  }
}
