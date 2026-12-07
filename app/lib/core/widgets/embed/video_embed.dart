import 'package:flutter/widgets.dart';

import 'video_embed_stub.dart'
    if (dart.library.js_interop) 'video_embed_web.dart'
    as impl;

/// The YouTube video id of a watch / share / embed link, or null.
String? youTubeId(String? url) {
  final uri = Uri.tryParse(url ?? '');
  if (uri == null || uri.scheme != 'https') return null;
  final host = uri.host.replaceFirst('www.', '').replaceFirst('m.', '');
  String? id;
  if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
    id = uri.queryParameters['v'];
    if (id == null && uri.pathSegments.length >= 2) {
      if (const {'embed', 'shorts', 'live'}.contains(uri.pathSegments.first)) {
        id = uri.pathSegments[1];
      }
    }
  } else if (host == 'youtu.be' && uri.pathSegments.isNotEmpty) {
    id = uri.pathSegments.first;
  }
  return id != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id) ? id : null;
}

/// Plays a YouTube video inside the page (Flutter Web: an iframe from
/// youtube-nocookie.com). On other platforms and in tests: a placeholder.
class YouTubeEmbed extends StatelessWidget {
  const YouTubeEmbed({super.key, required this.videoId});

  final String videoId;

  @override
  Widget build(BuildContext context) => impl.buildYouTubeEmbed(videoId);
}
