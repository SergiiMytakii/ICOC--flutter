import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:go_router/go_router.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/routes/app_routes.dart';
import 'package:icoc/presentation/widget/reading_styles.dart';
import 'package:icoc/domain/model/notifications/notifications_model.dart';

class NotificationCard extends StatelessWidget {
  final NotificationsModel notification;
  final ValueChanged<String?> onMarkAsRead;
  static final String _appHost = Uri.parse(ICOC_WEB_PAGE).host;

  const NotificationCard({
    super.key,
    required this.notification,
    required this.onMarkAsRead,
  });

  void _open(BuildContext context, String link) {
    final uri = Uri.tryParse(link);
    String? target;

    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      // Treat app-domain URLs as internal routes.
      final isAppHost = uri.host == _appHost;
      if (isAppHost) {
        target = uri.path.isEmpty ? '/' : uri.path;
        if (uri.hasQuery) {
          target = '$target?${uri.query}';
        }
      } else {
        context.go('/$WEBVIEW_SCREEN', extra: link);
        return;
      }
    } else {
      target = link.startsWith('/') ? link : '/$link';
    }

    final segments = Uri.parse(target).pathSegments;
    if (segments.isEmpty) {
      context.go(target);
      return;
    }
    if (segments.isNotEmpty) {
      final first = segments.first;
      final known = {
        SONGBOOK,
        Q_AND_ANSVERS,
        VIDEO,
        BIBLE_STUDY,
        INSIGHTS,
        NOTIFICATIONS_SCREEN,
        SETTINGS,
        SHARE_APP_SCREEN,
        TERMS_OF_USE,
        ABOUT_APP_SCREEN,
      };
      if (known.contains(first)) {
        context.go(target);
        return;
      }
    }
    context.go('/$WEBVIEW_SCREEN', extra: link);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final version = notification.notifications.first;
    final read = notification.isRead;
    final link = version.link;
    void open() {
      if (!read) onMarkAsRead(notification.id);
      if (link != null && link.isNotEmpty) _open(context, link);
    }

    return InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(read ? Icons.drafts_outlined : Icons.mark_email_unread_outlined,
              semanticLabel:
                  (read ? 'notification_read' : 'notification_unread').tr(),
              color: read ? colors.onSurfaceVariant : colors.error,
              size: 23),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(version.title,
                  style: theme.textTheme.titleMedium!.copyWith(
                    fontWeight: read ? FontWeight.w500 : FontWeight.w700,
                    color: colors.onSurface,
                  )),
              const SizedBox(height: 5),
              if (version.text.trim().startsWith('<'))
                Html(data: version.text, style: readingStyles(context, 16))
              else
                Text(version.text,
                    style: theme.textTheme.bodyLarge!.copyWith(
                        height: 1.4,
                        color:
                            read ? colors.onSurfaceVariant : colors.onSurface)),
              if (link != null && link.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: open,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: Text('Open'.tr()),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
