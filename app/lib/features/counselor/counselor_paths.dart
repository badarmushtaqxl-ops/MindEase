import '../../core/routing/app_paths.dart';

/// The counselor portal's own paths (only this feature opens them; the host
/// only needs [AppPaths.counselorHome]).
class CounselorPaths {
  const CounselorPaths._();

  static const home = AppPaths.counselorHome;
  static const sessions = '$home/sessions';
  static const students = '$home/students';
  static const notes = '$home/notes';
  static const profile = '$home/profile';

  /// One shared student's levels (full screen, outside the tabs).
  static String student(String id) => '$home/student/$id';
}
