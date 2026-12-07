import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/widgets/app_snack.dart';
import '../data/admin_api.dart';
import '../state/admin_providers.dart';
import 'admin_widgets.dart';
import 'content_form.dart';

/// Content manager (M6 data): add, edit, hide (soft delete — favourites and
/// ratings stay), show again, and a thumbnail picture per item.
class ContentPage extends ConsumerStatefulWidget {
  const ContentPage({super.key});

  @override
  ConsumerState<ContentPage> createState() => _ContentPageState();
}

class _ContentPageState extends ConsumerState<ContentPage> {
  bool _showHidden = true;

  void _reload() {
    ref.invalidate(adminContentProvider);
    ref.invalidate(adminCountsProvider);
  }

  Future<void> _edit([AdminContent? item]) async {
    final api = ref.read(adminApiProvider);
    final saved = await showDialog<AdminContent>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ContentFormDialog(
        item: item,
        save: (draft) => item == null
            ? api.createContent(draft)
            : api.updateContent(item.id, draft),
      ),
    );
    if (saved == null || !mounted) return;
    showAppSnack(
      context,
      item == null ? 'Content added.' : 'Content saved.',
      kind: SnackKind.success,
    );
    _reload();
  }

  Future<void> _hide(AdminContent c) async {
    final ok = await confirmAction(
      context,
      title: 'Hide "${c.titleEn}"?',
      message:
          'Students will no longer see it. Favourites and ratings are kept, '
          'and you can show it again later.',
      confirm: 'Hide',
      danger: true,
    );
    if (!ok || !mounted) return;
    await runAction(
      context,
      () => ref.read(adminApiProvider).hideContent(c.id),
      done: 'Content hidden.',
    );
    _reload();
  }

  Future<void> _show(AdminContent c) async {
    await runAction(
      context,
      () => ref
          .read(adminApiProvider)
          .updateContent(c.id, ContentDraft.from(c).withActive(true)),
      done: 'Content published again.',
    );
    _reload();
  }

  Future<void> _upload(AdminContent c) async {
    final image = await ref.read(imagePickerProvider)();
    if (image == null || !mounted) return;
    final ok = await runAction(
      context,
      () => ref.read(adminApiProvider).uploadThumbnail(c.id, image),
      done: 'Thumbnail saved.',
    );
    if (ok) {
      ref.invalidate(thumbnailProvider(c.id));
      _reload();
    }
  }

  Future<void> _removeThumbnail(AdminContent c) async {
    final ok = await runAction(
      context,
      () => ref.read(adminApiProvider).removeThumbnail(c.id),
      done: 'Thumbnail removed.',
    );
    if (ok) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(adminContentProvider);
    return AdminPage(
      subtitle: 'Exercises, articles, stories, music and videos for students',
      actions: [
        FilterChip(
          key: const ValueKey('content-show-hidden'),
          label: const Text('Show hidden items'),
          selected: _showHidden,
          onSelected: (v) => setState(() => _showHidden = v),
        ),
        RefreshButton(onPressed: _reload),
        FilledButton.icon(
          key: const ValueKey('content-add'),
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Add content'),
        ),
      ],
      children: [
        data.when(
          loading: () => const TableSkeleton(),
          error: (e, _) => ErrorState(error: e, onRetry: _reload),
          data: (all) {
            final q = ref.watch(adminSearchProvider).toLowerCase();
            final list = all
                .where((c) => _showHidden || c.isActive)
                .where(
                  (c) =>
                      q.isEmpty ||
                      c.titleEn.toLowerCase().contains(q) ||
                      c.slug.contains(q) ||
                      c.type.contains(q),
                )
                .toList();
            if (list.isEmpty) {
              return Panel(
                child: EmptyState(
                  message: q.isEmpty
                      ? 'No content yet. Use "Add content".'
                      : 'No content matches "$q".',
                  icon: Icons.library_add_outlined,
                ),
              );
            }
            return Panel(
              icon: Icons.library_books_outlined,
              title:
                  '${all.where((c) => c.isActive).length} published · '
                  '${all.where((c) => !c.isActive).length} hidden',
              child: WideTable(
                columns: const [
                  'Picture',
                  'Title',
                  'Type',
                  'Levels',
                  'Status',
                  'Actions',
                ],
                rows: [for (final c in list) _row(c)],
              ),
            );
          },
        ),
      ],
    );
  }

  DataRow _row(AdminContent c) {
    return DataRow(
      key: ValueKey('content-${c.slug}'),
      cells: [
        DataCell(_Thumb(c)),
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.titleEn,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                '${c.slug} · ${c.durationMinutes} min',
                style: TextStyle(color: context.tokens.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
        DataCell(Pill(humanize(c.type), tone: Tone.info)),
        DataCell(
          Text(c.targetLevels.isEmpty ? 'Any' : c.targetLevels.join(', ')),
        ),
        DataCell(
          c.isActive
              ? Pill.status('published')
              : const Pill('Hidden', tone: Tone.neutral),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              IconButton(
                key: ValueKey('edit-${c.slug}'),
                tooltip: 'Edit',
                onPressed: () => _edit(c),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                key: ValueKey('thumb-${c.slug}'),
                tooltip: c.hasThumbnail ? 'Change picture' : 'Upload picture',
                onPressed: () => _upload(c),
                icon: const Icon(Icons.add_photo_alternate_outlined),
              ),
              if (c.hasThumbnail)
                IconButton(
                  key: ValueKey('thumb-remove-${c.slug}'),
                  tooltip: 'Remove picture',
                  onPressed: () => _removeThumbnail(c),
                  icon: const Icon(Icons.hide_image_outlined),
                ),
              if (c.isActive)
                IconButton(
                  key: ValueKey('hide-${c.slug}'),
                  tooltip: 'Hide from students',
                  color: context.tokens.danger,
                  onPressed: () => _hide(c),
                  icon: const Icon(Icons.visibility_off_outlined),
                )
              else
                IconButton(
                  key: ValueKey('show-${c.slug}'),
                  tooltip: 'Publish again',
                  onPressed: () => _show(c),
                  icon: const Icon(Icons.visibility_outlined),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Thumb extends ConsumerWidget {
  const _Thumb(this.c);

  final AdminContent c;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    const size = 48.0;
    Widget box(Widget child) => ClipRRect(
      borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
      child: Container(
        width: size,
        height: size,
        color: t.accentSoft,
        child: child,
      ),
    );
    if (!c.hasThumbnail) {
      return box(Icon(Icons.image_outlined, color: t.textSubtle, size: 22));
    }
    return ref
        .watch(thumbnailProvider(c.id))
        .when(
          loading: () => const Skeleton(width: size, height: size, radius: 12),
          error: (_, _) =>
              box(Icon(Icons.broken_image_outlined, color: t.textSubtle)),
          data: (bytes) => box(
            Image.memory(
              bytes,
              key: ValueKey('thumb-image-${c.slug}'),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.broken_image_outlined),
            ),
          ),
        );
  }
}
