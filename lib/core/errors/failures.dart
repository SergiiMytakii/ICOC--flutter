import 'package:easy_localization/easy_localization.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'failures.freezed.dart';

@freezed
class Failure with _$Failure {
  const factory Failure.serverError() = ServerError;
  const factory Failure.networkError() = NetworkError;
  const factory Failure.openAiError() = OpenAiError;
  const factory Failure.notFound() = NotFound;
  const factory Failure.unknown() = Unknown;
  const factory Failure.internal() = InternalError;

  String toUserFriendlyMessage() {
    return when(
      serverError: () => 'serverError'.tr(),
      networkError: () => 'networkError'.tr(),
      notFound: () => 'notFound'.tr(),
      unknown: () => 'unknown'.tr(),
      openAiError: () => 'openAiError'.tr(),
      internal: () => 'internal'.tr(),
    );
  }

  const Failure._();
}
