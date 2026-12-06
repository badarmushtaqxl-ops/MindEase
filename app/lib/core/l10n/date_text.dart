import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Date + time in the app's language. Roman Urdu (Latin script) uses English
/// month names, so the line stays left-to-right and readable; Urdu uses Urdu.
String dateTimeText(BuildContext context, DateTime t) {
  final l = Localizations.localeOf(context);
  final code = l.languageCode == 'ur' && l.scriptCode != 'Latn' ? 'ur' : 'en';
  return '${DateFormat.yMMMd(code).format(t)} · ${DateFormat.jm(code).format(t)}';
}

/// A date only ("Dec 7, 2026"), in the app's language.
String dateText(BuildContext context, DateTime t) {
  final l = Localizations.localeOf(context);
  final code = l.languageCode == 'ur' && l.scriptCode != 'Latn' ? 'ur' : 'en';
  return DateFormat.yMMMEd(code).format(t);
}
