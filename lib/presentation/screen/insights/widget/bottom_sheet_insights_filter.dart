import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:icoc/core/notifications/push_notification_service.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/insights/insights_bloc.dart';
import 'package:icoc/presentation/bloc/insights/insights_event.dart';
import 'package:icoc/presentation/bloc/insights/insights_state.dart';
import 'package:icoc/presentation/widget/language_filter_sheet.dart';

class BottomSheetInsightsFilter extends StatelessWidget {
  const BottomSheetInsightsFilter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<InsightsBloc, InsightsState>(
      builder: (context, state) => state.maybeMap(
        loaded: (feed) => LanguageFilterSheet(
          languages: {
            for (final code in feed.availableLanguages)
              code: feed.selectedLanguages[code] == true,
          },
          onChanged: (languages) {
            final selected = Map<String, bool>.from(languages);
            unawaited(getIt<PushNotificationService>()
                .syncTopicLangSubscriptionsFor('insights', selected));
            context
                .read<InsightsBloc>()
                .add(InsightsEvent.languagesChanged(selected));
          },
        ),
        error: (error) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text(error.message, textAlign: TextAlign.center),
        ),
        orElse: () => const Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator.adaptive(),
        ),
      ),
    );
  }
}
