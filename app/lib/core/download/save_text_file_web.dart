import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// A Blob + a hidden link click: the browser's normal download.
Future<bool> saveTextFile(String name, String text, {String mime = ''}) async {
  // A BOM so Excel opens the UTF-8 file (names in Urdu) correctly.
  final bytes = utf8.encode('\uFEFF$text');
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mime.isEmpty ? 'text/plain' : mime),
  );
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = name
    ..style.display = 'none';
  web.document.body?.append(a);
  a.click();
  a.remove();
  web.URL.revokeObjectURL(url);
  return true;
}
