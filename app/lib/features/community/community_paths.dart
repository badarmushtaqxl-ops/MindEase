import '../../core/routing/app_paths.dart';

/// Paths inside the community feature (other features use [AppPaths.community]).
class CommunityPaths {
  const CommunityPaths._();

  static const feed = AppPaths.community;
  static const newPost = '${AppPaths.community}/new';
  static const mine = '${AppPaths.community}/mine';
  static String post(String id) => '${AppPaths.community}/post/$id';
  static String edit(String id) => '${AppPaths.community}/post/$id/edit';
}
