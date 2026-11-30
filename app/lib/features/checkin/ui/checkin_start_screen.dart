import 'package:flutter/material.dart';

import '../../../core/widgets/state_views.dart';

/// Placeholder until the question screens are built (prompt 4).
class CheckinStartScreen extends StatelessWidget {
  const CheckinStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check-in')),
      body: const EmptyView(
        icon: Icons.quiz_outlined,
        message: 'The 10 check-in questions will appear here.',
      ),
    );
  }
}
