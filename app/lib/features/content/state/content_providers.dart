import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content_api.dart';

/// What the library shows: one type (null = all), favourites only, a search.
typedef LibraryFilter = ({ContentType? type, bool favourites, String query});

class LibraryFilterController extends Notifier<LibraryFilter> {
  @override
  LibraryFilter build() => (type: null, favourites: false, query: '');

  void setType(ContentType? type) =>
      state = (type: type, favourites: false, query: state.query);

  void showFavourites() =>
      state = (type: null, favourites: true, query: state.query);

  void search(String q) =>
      state = (type: state.type, favourites: state.favourites, query: q);
}

final libraryFilterProvider =
    NotifierProvider<LibraryFilterController, LibraryFilter>(
      LibraryFilterController.new,
    );

final libraryItemsProvider = FutureProvider.autoDispose<List<ContentItem>>((
  ref,
) {
  final f = ref.watch(libraryFilterProvider);
  return ref
      .watch(contentApiProvider)
      .list(type: f.type, favourites: f.favourites, query: f.query);
});

final contentItemProvider = FutureProvider.autoDispose
    .family<ContentItem, String>(
      (ref, id) => ref.watch(contentApiProvider).get(id),
    );

final suggestionsProvider = FutureProvider.autoDispose<List<Suggestion>>(
  (ref) => ref.watch(contentApiProvider).suggestions(),
);
