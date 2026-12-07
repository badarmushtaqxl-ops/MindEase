import 'package:flutter/material.dart';

/// Not on the web (phone, tests): no player inside the app.
Widget buildYouTubeEmbed(String videoId) => ColoredBox(
  key: ValueKey('embed-$videoId'),
  color: const Color(0xFF1F2A28),
  child: const Center(
    child: Icon(Icons.play_circle_outline, color: Colors.white70, size: 48),
  ),
);
