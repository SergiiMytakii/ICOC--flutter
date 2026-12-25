import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart' as html;

Map<String, html.Style> readingStyles(BuildContext context, double fontSize) {
  final colors = Theme.of(context).colorScheme;
  final size = html.FontSize(fontSize);
  final link = html.Style(
    color: colors.primary,
    textDecoration: TextDecoration.underline,
    textDecorationColor: colors.primary,
  );
  return {
    // Replace both colors together so imported backgrounds stay readable.
    '*': html.Style(
        color: colors.onSurface, backgroundColor: Colors.transparent),
    'mark': html.Style(backgroundColor: colors.surfaceContainerHighest),
    'body': html.Style(
      fontSize: size,
      margin: html.Margins.zero,
      lineHeight: html.LineHeight.number(1.5),
    ),
    'p': html.Style(fontSize: size),
    'h5': html.Style(fontSize: size, fontWeight: FontWeight.bold),
    'a': link,
    'a *': link,
  };
}
