import 'save_text_file_stub.dart'
    if (dart.library.js_interop) 'save_text_file_web.dart'
    as impl;

/// Saves [text] as a file called [name] (the browser downloads it). Returns
/// false where that is not possible (phone, tests): the caller then offers
/// to copy the text instead.
Future<bool> saveTextFile(
  String name,
  String text, {
  String mime = 'text/csv',
}) => impl.saveTextFile(name, text, mime: mime);
