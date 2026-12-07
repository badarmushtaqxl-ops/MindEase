import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/help_sheet.dart';
import '../data/community_api.dart';
import '../data/community_models.dart';

/// The help message in the app's language (shown before anything else when
/// the safety check fires).
Future<void> showCommunityHelp(BuildContext context) => showHelpSheet(
  context,
  locale: Localizations.localeOf(context),
  direction: Directionality.of(context),
);

void showSnack(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

String errorText(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Please try again.';

/// Report sheet: pick a reason. Returns null when cancelled.
Future<ReportReason?> showReportDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  String label(ReportReason r) => switch (r) {
    ReportReason.unkind => l10n.communityReasonUnkind,
    ReportReason.harmful => l10n.communityReasonHarmful,
    ReportReason.spam => l10n.communityReasonSpam,
    ReportReason.privateInfo => l10n.communityReasonPrivate,
    ReportReason.other => l10n.communityReasonOther,
  };
  return showDialog<ReportReason>(
    context: context,
    builder: (ctx) => SimpleDialog(
      key: const ValueKey('report-dialog'),
      title: Text(l10n.communityReportTitle),
      children: [
        for (final r in ReportReason.values)
          SimpleDialogOption(
            key: ValueKey('report-${r.apiCode}'),
            onPressed: () => Navigator.of(ctx).pop(r),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(label(r)),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.communityCancel),
          ),
        ),
      ],
    ),
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final PostStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (text, color) = switch (status) {
      PostStatus.published => ('', AppColors.levelLow),
      PostStatus.held => (l10n.communityStatusHeld, AppColors.levelHigh),
      PostStatus.underReview => (
        l10n.communityStatusReview,
        AppColors.levelModerate,
      ),
      PostStatus.removed => (l10n.communityStatusRemoved, AppColors.textMuted),
    };
    if (text.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}

/// Alias line: anonymous avatar + name (+ Counselor label).
class AuthorLine extends StatelessWidget {
  const AuthorLine({
    super.key,
    required this.alias,
    this.isCounselor = false,
    this.trailing,
  });

  final String alias;
  final bool isCounselor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        const CircleAvatar(
          radius: 16,
          backgroundColor: AppColors.mint,
          child: Icon(Icons.person_outline, size: 18, color: AppColors.primary),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            alias,
            style: text.titleSmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (isCounselor) ...[
          const SizedBox(width: 8),
          Container(
            key: const ValueKey('counselor-label'),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.counselorBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              AppLocalizations.of(context).communityCounselor,
              style: text.labelSmall?.copyWith(color: AppColors.counselorFg),
            ),
          ),
        ],
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

/// "Support" (the like) with its count. Updates itself from the server reply.
class SupportButton extends ConsumerStatefulWidget {
  const SupportButton({super.key, required this.post});

  final Post post;

  @override
  ConsumerState<SupportButton> createState() => _SupportButtonState();
}

class _SupportButtonState extends ConsumerState<SupportButton> {
  late int _count = widget.post.supportCount;
  late bool _on = widget.post.iSupport;
  bool _busy = false;

  Future<void> _toggle() async {
    setState(() => _busy = true);
    try {
      final (count, on) = await ref
          .read(communityApiProvider)
          .setSupport(widget.post.id, !_on);
      if (mounted) {
        setState(() {
          _count = count;
          _on = on;
        });
      }
    } catch (e) {
      if (mounted) showSnack(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      key: ValueKey('support-${widget.post.id}'),
      onPressed: _busy || widget.post.status != PostStatus.published
          ? null
          : _toggle,
      icon: Icon(
        _on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        color: AppColors.primary,
      ),
      label: Text('${AppLocalizations.of(context).communitySupport} · $_count'),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onTap,
    this.menu,
    this.maxLines,
  });

  final Post post;
  final VoidCallback? onTap;
  final Widget? menu;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthorLine(alias: post.alias, trailing: menu),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Text(
                  post.text,
                  maxLines: maxLines,
                  overflow: maxLines == null ? null : TextOverflow.ellipsis,
                  style: text.bodyLarge,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  SupportButton(post: post),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text('${post.replyCount}', style: text.bodyMedium),
                  const Spacer(),
                  StatusChip(post.status),
                  const SizedBox(width: 8),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
