import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/injection.dart';
import 'package:icoc/presentation/bloc/feedback_bloc/feedback_bloc.dart';
import 'package:icoc/presentation/widget/custom_button.dart';

class FeedbackForm extends StatefulWidget {
  const FeedbackForm({super.key});

  @override
  State<FeedbackForm> createState() => _FeedbackFormState();
}

class _FeedbackFormState extends State<FeedbackForm> {
  final _feedback = TextEditingController();
  final _name = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _feedback.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final feedback = _feedback.text.trim();
    if (feedback.isNotEmpty) {
      getIt<FeedbackBloc>().add(FeedbackEvent.insertRequested(
        feedback: feedback,
        name: _name.text.trim(),
      ));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                              child: Text('feedback_write'.tr(),
                                  style: theme.textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w600))),
                          CloseButton(
                              onPressed: () => Navigator.of(context).pop()),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                            'We would love to hear your feedbacks and suggestions!'
                                .tr(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant)),
                        const SizedBox(height: 20),
                        TextFormField(
                          controller: _name,
                          autofocus: true,
                          textInputAction: TextInputAction.next,
                          keyboardType: TextInputType.name,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                              labelText: 'Your name'.tr(), errorMaxLines: 3),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Please enter your name'.tr()
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _feedback,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                              hintText: 'Write your feedback here...'.tr(),
                              hintMaxLines: 3,
                              errorMaxLines: 3),
                          minLines: 3,
                          maxLines: 10,
                          validator: (value) => value == null || value.isEmpty
                              ? 'Please enter your feedback'.tr()
                              : null,
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              CustomButton(
                  onPressed: _submit,
                  child: Text('Submit Feedback'.tr(),
                      textAlign: TextAlign.center)),
            ],
          ),
        ),
      ),
    );
  }
}
