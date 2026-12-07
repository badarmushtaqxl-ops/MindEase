import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _registered = <String>{};

/// An iframe with the YouTube player (privacy-enhanced domain, no autoplay).
Widget buildYouTubeEmbed(String videoId) {
  final type = 'mindease-youtube-$videoId';
  if (_registered.add(type)) {
    ui_web.platformViewRegistry.registerViewFactory(type, (int _) {
      return web.HTMLIFrameElement()
        ..src = 'https://www.youtube-nocookie.com/embed/$videoId?rel=0'
        ..allow = 'accelerometer; encrypted-media; gyroscope; picture-in-picture; fullscreen'
        ..allowFullscreen = true
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%';
    });
  }
  return HtmlElementView(key: ValueKey('embed-$videoId'), viewType: type);
}
