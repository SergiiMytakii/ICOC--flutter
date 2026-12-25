import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:icoc/presentation/widget/custom_button.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:icoc/core/constants.dart';
import 'package:icoc/core/helpers/app_toast.dart';

class AddSongScreen extends StatefulWidget {
  const AddSongScreen({super.key});

  @override
  State<AddSongScreen> createState() => _AddSongScreenState();
}

class _AddSongScreenState extends State<AddSongScreen> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController textController = TextEditingController();
  final TextEditingController linkController = TextEditingController();
  final _form = GlobalKey<FormState>();
  final _titleFocus = FocusNode();
  final _textFocus = FocusNode();
  @override
  void dispose() {
    _titleFocus.dispose();
    _textFocus.dispose();
    titleController.dispose();
    descriptionController.dispose();
    textController.dispose();
    linkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodyMedium!
        .copyWith(color: theme.colorScheme.onSurfaceVariant);
    return Scaffold(
      appBar: AppBar(
        title: Text('New song'.tr()),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text(
                        'add_song'.tr(),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      focusNode: _titleFocus,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Add title'.tr()
                              : null,
                      controller: titleController,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        contentPadding: const EdgeInsets.all(14),
                        labelText: 'Title'.tr(),
                        hintText: 'Add here title of the song'.tr(),
                        hintStyle: secondary,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      controller: descriptionController,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        contentPadding: const EdgeInsets.all(14),
                        labelText: 'Description'.tr(),
                        hintText:
                            'Add here information like author, church etc...'
                                .tr(),
                        hintStyle: secondary,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      maxLines: 5,
                      focusNode: _textFocus,
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Add text'.tr()
                              : null,
                      controller: textController,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        contentPadding: const EdgeInsets.all(14),
                        labelText: 'Text and chords'.tr(),
                        hintText: 'Add here text of the song, chords'.tr(),
                        hintStyle: secondary,
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    TextFormField(
                      controller: linkController,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        errorMaxLines: 3,
                        contentPadding: const EdgeInsets.all(14),
                        labelText: 'Link'.tr(),
                        hintText: 'Add here link'.tr(),
                        hintStyle: secondary,
                        hintMaxLines: 2,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    CustomButton(
                      onPressed: () => sendEmail(context),
                      child: Text('open_mail'.tr()),
                    ),
                    const SizedBox(
                      height: 24,
                    ),
                    Text(
                      'suggestion to get admin panel'.tr(),
                      style: secondary,
                      textAlign: TextAlign.center,
                    ),
                  ]),
            )),
      ),
    );
  }

  void sendEmail(BuildContext context) async {
    if (!_form.currentState!.validate()) {
      (titleController.text.trim().isEmpty ? _titleFocus : _textFocus)
          .requestFocus();
      return;
    }

    final body = 'Title: ${titleController.text}\n'
        'Description: ${descriptionController.text}\n'
        'Link: ${linkController.text}\n\n'
        '${textController.text}';
    final uri = Uri(
        scheme: 'mailto',
        path: email,
        query: 'subject=ICOC%20app&body=${Uri.encodeComponent(body)}');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The device may have no mail client.
    }
    if (context.mounted) {
      AppToast.show(context, title: 'Error'.tr(), body: 'mail_failure'.tr());
    }
  }
}
