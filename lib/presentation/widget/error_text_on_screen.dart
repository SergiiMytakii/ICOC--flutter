import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/presentation/widget/content_notice.dart';

class ErrorTextOnScreen extends StatelessWidget {
  final String message;
  final VoidCallback? retry;
  const ErrorTextOnScreen({super.key, this.message = '', this.retry});

  @override
  Widget build(BuildContext context) => ContentNotice(
        title: 'Error'.tr(),
        subtitle: message.isEmpty ? 'notFound'.tr() : message,
        icon: Icons.error_outline,
        actionLabel: retry == null
            ? MaterialLocalizations.of(context).backButtonTooltip
            : 'comments_retry'.tr(),
        onAction: retry ?? () => Navigator.maybePop(context),
      );
}
