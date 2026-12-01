import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/community_api.dart';
import 'community_widgets.dart';

/// New post, or edit of my own post ([postId] + [initialText]). Shows the
/// anonymous name and the community rules. If the safety check fires, the help
/// message comes first and the post is not published (or the edit not saved).
/// Pops with true when something was published / saved.
class ComposeScreen extends ConsumerStatefulWidget {
  const ComposeScreen({super.key, this.postId, this.initialText});

  final String? postId;
  final String? initialText;

  @override
  ConsumerState<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends ConsumerState<ComposeScreen> {
  late final _text = TextEditingController(text: widget.initialText ?? '');
  bool _busy = false;

  bool get _editing => widget.postId != null;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final words = _text.text.trim();
    if (words.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final api = ref.read(communityApiProvider);
    try {
      final r = _editing
          ? await api.edit(widget.postId!, words)
          : await api.create(words);
      if (!mounted) return;
      setState(() => _busy = false);
      if (r.showHelp) {
        // Danger signals win: help first, then "not published".
        await showCommunityHelp(context);
        if (!mounted) return;
        showSnack(
          context,
          _editing ? l10n.communityEditNotSaved : l10n.communityNotPublished,
        );
        if (!_editing) context.pop(false);
        return;
      }
      showSnack(context, l10n.communityPosted);
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showSnack(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final alias = ref.watch(myAliasProvider).value;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l10n.communityEdit : l10n.communityNewPost),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (alias != null)
            Text(
              l10n.communityPostAs(alias),
              key: const ValueKey('compose-alias'),
              style: text.titleSmall,
            ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.mint,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(l10n.communityRules, style: text.bodyMedium),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('compose-text'),
            controller: _text,
            minLines: 6,
            maxLines: 12,
            maxLength: 2000,
            decoration: InputDecoration(hintText: l10n.communityHint),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          PrimaryButton(
            key: const ValueKey('compose-submit'),
            label: _editing ? l10n.communitySave : l10n.communityPublish,
            loading: _busy,
            onPressed: _text.text.trim().isEmpty ? null : _submit,
          ),
        ],
      ),
    );
  }
}
