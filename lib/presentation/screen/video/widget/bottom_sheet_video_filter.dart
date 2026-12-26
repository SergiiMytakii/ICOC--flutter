import 'dart:async';

import 'package:flutter/material.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/video_bloc/video_bloc.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';

class BottomSheetVideoFilter extends StatefulWidget {
  const BottomSheetVideoFilter({super.key});

  @override
  State<BottomSheetVideoFilter> createState() => _BottomSheetVideoFilterState();
}

class _BottomSheetVideoFilterState extends State<BottomSheetVideoFilter> {
  final handler = getIt<VideosUserLanguagesHandler>();

  @override
  Widget build(BuildContext context) {
    return LanguageFilterSheet(
      languages: handler.languages,
      onChanged: (languages) async {
        await handler.saveVisibleLanguages(languages);
        unawaited(getIt<PushNotificationService>()
            .syncTopicLangSubscriptionsFor('video', handler.preferences));
        getIt<VideoBloc>().add(const VideoEvent.listRequested());
        if (mounted) setState(() {});
      },
    );
  }
}
