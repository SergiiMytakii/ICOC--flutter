import 'package:bloc/bloc.dart';
import 'package:icoc/domain/model/feedback/feedback_model.dart';
import 'package:icoc/domain/repository/feedback_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'feedback_state.dart';
part 'feedback_bloc.freezed.dart';

@singleton
class FeedbackBloc extends Cubit<FeedbackState> {
  final FeedbackRepository feedbackRepository;
  FeedbackBloc(this.feedbackRepository) : super(const FeedbackState.initial());

  int _revision = 0;

  Future<void> refresh() async {
    final revision = ++_revision;
    emit(const FeedbackState.loading());
    final result = await feedbackRepository.getFeedbackList();
    if (isClosed || revision != _revision) return;
    return result.fold(
      (failure) => emit(FeedbackState.error(failure.toUserFriendlyMessage())),
      (feedbacks) => emit(FeedbackState.getFeedbackListSuccess(feedbacks)),
    );
  }

  Future<String?> submit(
      {required String name, required String feedback}) async {
    final result = await feedbackRepository.insertFeedback(name, feedback);
    return result.fold((failure) => failure.toUserFriendlyMessage(), (_) {
      if (!isClosed) refresh();
      return null;
    });
  }
}
