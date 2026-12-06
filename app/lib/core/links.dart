import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens an https link (content media, meeting link) in the phone's browser
/// or app. Returns false when it could not. Tests override it.
typedef LinkOpener = Future<bool> Function(String url);

final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => (url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  },
);
