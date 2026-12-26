import 'package:go_router/go_router.dart';
import 'package:icoc/core/constants.dart';
import 'package:icoc/core/routes/app_router.dart';
import 'package:icoc/core/routes/app_routes.dart';

/// Both notification entry points resolve the same address. Only a card
/// can open an external site, after the user has seen the message.
class NotificationLink {
  final Uri? route;
  final String? webUrl;

  const NotificationLink._({this.route, this.webUrl});

  static final _host = Uri.parse(ICOC_WEB_PAGE).host;

  factory NotificationLink.parse(Object? raw) {
    const invalid = NotificationLink._();
    if (raw is! String || raw.trim().isEmpty) return invalid;
    final link = raw.trim();
    final uri = Uri.tryParse(link);
    if (uri == null) return invalid;
    final web = uri.isScheme('https') || uri.isScheme('http');
    if (web && uri.host.isEmpty) return invalid;
    if (!web && (uri.hasScheme || uri.hasAuthority)) return invalid;
    final fallback = web ? NotificationLink._(webUrl: link) : invalid;
    if (web && uri.host != _host) return fallback;

    final path = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
    if (path.startsWith('//')) return fallback;
    final target = Uri.tryParse(uri.hasQuery ? '$path?${uri.query}' : path);
    if (target == null) return invalid;
    try {
      final normalized = RouteConfiguration.normalizeUri(target);
      // Uri.tryParse accepts invalid UTF-8 which would fail on the target screen.
      Uri.decodeQueryComponent(normalized.query);
      if (normalized.path == '/$WEBVIEW_SCREEN' ||
          router.configuration.findMatch(normalized).isError) {
        return fallback;
      }
      return NotificationLink._(route: normalized);
    } on FormatException {
      return invalid;
    }
  }
}
