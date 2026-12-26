import 'dart:async';

import 'package:flutter/material.dart';
import 'package:icoc/core/user_languages.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/bible_study_bloc/bible_study_bloc.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';

class BottomSheetBibleStudyFilter extends StatefulWidget {
  const BottomSheetBibleStudyFilter({super.key});

  @override
  State<BottomSheetBibleStudyFilter> createState() =>
      _BottomSheetBibleStudyFilterState();
}

class _BottomSheetBibleStudyFilterState
    extends State<BottomSheetBibleStudyFilter> {
  final handler = getIt<BibleStudyUserLanguagesHandler>();

  @override
  Widget build(BuildContext context) {
    return LanguageFilterSheet(
      languages: handler.languages,
      onChanged: (languages) async {
        await handler.saveVisibleLanguages(languages);
        unawaited(getIt<PushNotificationService>()
            .syncTopicLangSubscriptionsFor('biblestudy', handler.preferences));
        getIt<BibleStudyBloc>().add(const BibleStudyEvent.listRequested());
        if (mounted) setState(() {});
      },
    );
  }
}
