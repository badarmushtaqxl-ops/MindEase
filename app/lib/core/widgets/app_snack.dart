import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum SnackKind { success, info, error }

/// One look for every short message: green with a tick when something was
/// saved, dark for information, red for a problem. Floating, 3 seconds.
void showAppSnack(
  BuildContext context,
  String text, {
  SnackKind kind = SnackKind.info,
  SnackBarAction? action,
}) {
  final (color, icon) = switch (kind) {
    SnackKind.success => (AppColors.primary, Icons.check_circle_rounded),
    SnackKind.info => (AppColors.primaryDark, Icons.info_outline_rounded),
    SnackKind.error => (AppColors.error, Icons.error_outline_rounded),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: color,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        action: action == null
            ? null
            : SnackBarAction(
                label: action.label,
                onPressed: action.onPressed,
                textColor: Colors.white,
              ),
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
}
