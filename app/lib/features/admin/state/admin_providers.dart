import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/admin_api.dart';
import 'admin_session.dart';

final adminApiProvider = Provider<AdminApi>(
  (ref) => AdminApi(ref.watch(apiClientProvider)),
);

/// main_admin.dart overrides this: was the page opened from an email link?
final openedByEmailLinkProvider = Provider<bool>((ref) => false);

/// The portal's login gate (one per app).
final adminSessionProvider = Provider<AdminSession>((ref) {
  final session = AdminSession(
    ref.watch(authServiceProvider),
    ref.watch(apiClientProvider),
    openedByEmailLink: ref.watch(openedByEmailLinkProvider),
  );
  ref.onDispose(session.dispose);
  return session;
});

/// Account totals for the side menu badges (open reports, waiting counselors).
final adminCountsProvider = FutureProvider.autoDispose<Counts>(
  (ref) => ref.watch(adminApiProvider).counts(),
);

/// The top bar search text (accounts and content pages filter by it).
class AdminSearch extends Notifier<String> {
  @override
  String build() => '';

  void set(String q) => state = q.trim();
}

final adminSearchProvider = NotifierProvider<AdminSearch, String>(
  AdminSearch.new,
);

/// Counselors waiting for approval (dashboard quick action).
final pendingCounselorsProvider = FutureProvider.autoDispose<List<Account>>(
  (ref) async =>
      (await ref
              .watch(adminApiProvider)
              .accounts(role: 'counselor', status: 'active'))
          .where((a) => a.waitingForApproval)
          .toList(),
);

/// Dashboard for 7, 14 or 30 days.
final dashboardProvider = FutureProvider.autoDispose.family<Dashboard, int>(
  (ref, days) => ref.watch(adminApiProvider).dashboard(days),
);

/// Accounts filter: role, status, search text (null = all).
typedef AccountFilter = ({String? role, String? status, String q});

final accountsProvider = FutureProvider.autoDispose
    .family<List<Account>, AccountFilter>(
      (ref, f) => ref
          .watch(adminApiProvider)
          .accounts(role: f.role, status: f.status, q: f.q),
    );

final adminContentProvider = FutureProvider.autoDispose<List<AdminContent>>(
  (ref) => ref.watch(adminApiProvider).content(),
);

final thumbnailProvider = FutureProvider.autoDispose.family<Uint8List, String>(
  (ref, id) => ref.watch(adminApiProvider).thumbnail(id),
);

final adminAppointmentsProvider = FutureProvider.autoDispose<Appointments>(
  (ref) => ref.watch(adminApiProvider).appointments(),
);

final reportsProvider = FutureProvider.autoDispose
    .family<List<ReportedItem>, String>(
      (ref, status) => ref.watch(adminApiProvider).reports(status),
    );

/// The newest [limit] activity lines ("Show more" asks for more).
final activityLogProvider = FutureProvider.autoDispose
    .family<List<ActivityItem>, int>(
      (ref, limit) => ref.watch(adminApiProvider).activityLog(limit: limit),
    );

/// Opens the browser's file chooser for a thumbnail (tests replace it).
final imagePickerProvider = Provider<Future<PickedImage?> Function()>(
  (ref) => () async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
    );
    if (file == null) return null;
    return PickedImage(file.name, await file.readAsBytes());
  },
);
