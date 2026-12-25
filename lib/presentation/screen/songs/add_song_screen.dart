import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
  bool valid = true;
  @override
  void dispose() {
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
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
              controller: titleController,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(14),
                errorText: valid ? null : 'Add title'.tr(),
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
                contentPadding: const EdgeInsets.all(14),
                labelText: 'Description'.tr(),
                hintText:
                    'Add here information like author, church etc...'.tr(),
                hintStyle: secondary,
              ),
            ),
            const SizedBox(
              height: 16,
            ),
            TextFormField(
              maxLines: 5,
              controller: textController,
              textCapitalization: TextCapitalization.sentences,
              keyboardType: TextInputType.text,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(14),
                errorText: valid ? null : 'Add text'.tr(),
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
              child: Text('Send'.tr()),
            ),
            const SizedBox(
              height: 24,
            ),
            Text(
              'suggestion to get admin panel'.tr(),
              style: secondary,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void sendEmail(BuildContext context) async {
    if (titleController.text.isEmpty || textController.text.isEmpty) {
      setState(() {
        valid = false;
      });
      return;
    } else {
      setState(() {
        valid = true;
      });
    }

    // ignore: prefer_interpolation_to_compose_strings
    final body = 'title:  ' +
        titleController.text +
        ' ________________________________________________ ' +
        'Description:  ' +
        descriptionController.text +
        ' ________________________________________________ ' +
        'Link: ' +
        linkController.text +
        ' ________________________________________________ ' +
        'Text :  ' +
        textController.text;
    final uri = Uri(
        scheme: 'mailto', path: email, query: 'subject=ICOC app&body=$body');

    if (await canLaunchUrl(uri)) {
      final result = await launchUrl(uri);
      if (result) {
        if (context.mounted) {
          AppToast.show(context,
              title: 'Email'.tr(), body: 'Email has been sent'.tr());
          await Future.delayed(const Duration(seconds: 1));
          context.pop();
        }
      }
    } else if (context.mounted) {
      AppToast.show(context,
          title: 'Error'.tr(), body: 'Can\'t open Email app'.tr());
    }
  }
}
