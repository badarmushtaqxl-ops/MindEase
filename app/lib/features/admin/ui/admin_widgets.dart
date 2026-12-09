import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/motion/motion.dart';

import 'package:intl/intl.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../core/widgets/app_snack.dart';

/// Admin UI building blocks. Colours come ONLY from [AdminTokens]
/// (context.tokens), so a dark set can be added later without widget changes.

String hiddenText(int minGroup) => 'Hidden (fewer than $minGroup)';
const hiddenLabel = 'Hidden (fewer than 5)';

/// Why a number is hidden (the info tooltip next to it).
String hiddenTip(int minGroup) =>
    'Fewer than $minGroup students — hidden to protect privacy';

/// "Never", "just now", "12 min ago", "2 h ago", "16 d ago".
String lastLoginText(DateTime? t, {DateTime? now}) {
  if (t == null) return 'Never';
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  return '${d.inDays} d ago';
}

/// "AR" for "Ali Raza", "A" for "Ali", the email's first letter otherwise.
String initialsOf(String name, [String? email]) {
  final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (words.isEmpty) {
    final e = (email ?? '').trim();
    return e.isEmpty ? '?' : e.characters.first.toUpperCase();
  }
  final first = words.first.characters.first;
  final last = words.length > 1 ? words.last.characters.first : '';
  return (first + last).toUpperCase();
}

const privacyLine =
    'Counts only. Small groups are hidden. Diaries, chats, counsellor notes '
    'and individual results are never shown here.';

String countText(int? n, [int minGroup = 5]) =>
    n == null ? hiddenText(minGroup) : NumberFormat.decimalPattern().format(n);

final _day = DateFormat('d MMM yyyy');
final _dayTime = DateFormat('d MMM yyyy, HH:mm');
String dayText(DateTime d) => _day.format(d);
String dayTimeText(DateTime d) => _dayTime.format(d);

/// "3 min ago", "2 h ago", "yesterday", "5 Dec".
String agoText(DateTime t, {DateTime? now}) {
  final d = (now ?? DateTime.now()).difference(t);
  if (d.inMinutes < 1) return 'just now';
  if (d.inMinutes < 60) return '${d.inMinutes} min ago';
  if (d.inHours < 24) return '${d.inHours} h ago';
  if (d.inDays == 1) return 'yesterday';
  if (d.inDays < 7) return '${d.inDays} days ago';
  return DateFormat('d MMM').format(t);
}

/// "content_thumbnail_set" → "Content thumbnail set".
String humanize(String code) {
  final s = code.replaceAll('_', ' ').trim();
  return s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// One admin page body: a line about the page and its actions, then the
/// content, at most 1360 wide. The page title is in the top bar.
class AdminPage extends StatelessWidget {
  const AdminPage({
    super.key,
    required this.subtitle,
    required this.children,
    this.actions = const [],
    this.badge,
  });

  final String subtitle;
  final List<Widget> actions;
  final List<Widget> children;

  /// E.g. the "Demo mode" label next to the subtitle.
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AdminTokens.gap),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1360),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: const ValueKey('page-header'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AdminTokens.gap,
                  vertical: 18,
                ),
                decoration: BoxDecoration(
                  gradient: t.headerBand,
                  borderRadius: BorderRadius.circular(AdminTokens.radius),
                  border: Border.all(color: t.border),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: t.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        ?badge,
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: actions,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AdminTokens.gap),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// A card that lifts a little under the mouse.
class HoverCard extends StatefulWidget {
  const HoverCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AdminTokens.gap),
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = BorderRadius.circular(AdminTokens.radius);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: widget.onTap == null
          ? MouseCursor.defer
          : SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: widget.color ?? t.surface,
          borderRadius: radius,
          border: Border.all(color: _hover ? t.borderStrong : t.border),
          boxShadow: t.shadowFor(hover: _hover),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onTap,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// A card with an optional heading row (title, small note, trailing).
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    this.title,
    this.note,
    this.trailing,
    this.icon,
    required this.child,
  });

  final String? title;
  final String? note;
  final Widget? trailing;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return HoverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: t.accent),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title!,
                            style: TextStyle(
                              color: t.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (note != null)
                            Text(
                              note!,
                              style: TextStyle(
                                color: t.textMuted,
                                fontSize: 12.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 16),
          ],
          child,
        ],
      ),
    );
  }
}

/// Lays out cards in as many equal columns as fit (each at least [minWidth]).
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    super.key,
    required this.children,
    this.minWidth = 200,
    this.gap = AdminTokens.gap,
  });

  final List<Widget> children;
  final double minWidth;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cols = ((box.maxWidth + gap) / (minWidth + gap)).floor().clamp(
          1,
          children.length,
        );
        final w = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final c in children) SizedBox(width: w, child: c)],
        );
      },
    );
  }
}

enum Tone { accent, success, warning, danger, info, highlight, neutral }

extension ToneColors on AdminTokens {
  (Color fg, Color bg) tone(Tone t) => switch (t) {
    Tone.accent => (accent, accentSoft),
    Tone.success => (success, successSoft),
    Tone.warning => (warning, warningSoft),
    Tone.danger => (danger, dangerSoft),
    Tone.info => (info, infoSoft),
    Tone.highlight => (highlight, highlightSoft),
    Tone.neutral => (textMuted, surfaceMuted),
  };
}

/// A dashboard number card: label, icon and the big number.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return HoverCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                // The whole label, on two lines if needed — never "…".
                child: Text(
                  label,
                  softWrap: true,
                  style: TextStyle(
                    color: t.textMuted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.goldSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 20, color: t.gold),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // A plain count counts up once; "Hidden (fewer than 5)" and other words
          // just fade in.
          _KpiValue(
            value: value,
            style: TextStyle(
              color: t.text,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiValue extends StatelessWidget {
  const _KpiValue({required this.value, required this.style});

  final String value;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (value.startsWith('Hidden')) {
      // Short "Hidden" in a card; the tooltip gives the reason.
      final min = int.tryParse(
        RegExp(r'\d+').firstMatch(value)?.group(0) ?? '',
      );
      return FadeSlideIn(
        child: HiddenValue(text: 'Hidden', minGroup: min ?? 5, fontSize: 22),
      );
    }
    final n = int.tryParse(value.replaceAll(',', ''));
    if (n == null) {
      return FadeSlideIn(
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      );
    }
    return CountUp(
      value: n.toDouble(),
      format: (v) => v.round().toString(),
      style: style,
    );
  }
}

/// Small coloured label: status of an account, an appointment or a post.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.accent});

  factory Pill.status(String status, {Key? key}) => Pill(
    humanize(status),
    key: key,
    tone: switch (status) {
      'active' || 'confirmed' || 'completed' || 'published' => Tone.success,
      'pending' || 'under_review' || 'held' || 'waiting' => Tone.warning,
      'suspended' || 'rejected' || 'removed' || 'deleted' => Tone.danger,
      'cancelled' || 'hidden' => Tone.neutral,
      _ => Tone.info,
    },
  );

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = context.tokens.tone(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// The privacy line shown on pages with counts.
class PrivacyNote extends StatelessWidget {
  const PrivacyNote({super.key, this.text = privacyLine});

  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: t.infoSoft,
        borderRadius: BorderRadius.circular(AdminTokens.radiusSmall),
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: t.info),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 13, color: t.text)),
          ),
        ],
      ),
    );
  }
}

/// A table that scrolls sideways on narrow windows.
class WideTable extends StatelessWidget {
  const WideTable({super.key, required this.columns, required this.rows});

  final List<String> columns;
  final List<DataRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: DataTable(
            headingRowColor: WidgetStatePropertyAll(t.surfaceMuted),
            dataRowColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.hovered) ? t.surfaceHover : null,
            ),
            headingTextStyle: TextStyle(
              fontWeight: FontWeight.w700,
              color: t.textMuted,
              fontSize: 13,
            ),
            dividerThickness: 0.6,
            dataRowMinHeight: 52,
            dataRowMaxHeight: 72,
            columns: [for (final c in columns) DataColumn(label: Text(c))],
            rows: rows,
          ),
        ),
      ),
    );
  }
}

/// A grey block that softly pulses while data loads.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: Color.lerp(t.skeleton, t.skeletonShine, _c.value),
          borderRadius: BorderRadius.circular(widget.radius),
        ),
      ),
    );
  }
}

/// Loading placeholder for a list or table page.
class TableSkeleton extends StatelessWidget {
  const TableSkeleton({super.key, this.rows = 6});

  final int rows;

  @override
  Widget build(BuildContext context) {
    return Panel(
      key: const ValueKey('skeleton'),
      child: Column(
        children: [
          for (var i = 0; i < rows; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  const Skeleton(width: 40, height: 40, radius: 12),
                  const SizedBox(width: 16),
                  Expanded(child: Skeleton(height: 14, width: 180.0 + i * 20)),
                  const SizedBox(width: 16),
                  const Skeleton(width: 90, height: 24, radius: 12),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// An empty or "nothing yet" state inside a card.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: t.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28, color: t.accent),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: t.textMuted),
          ),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// An error inside a card, with "Try again".
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final message = error is ApiException
        ? (error as ApiException).message
        : 'Something went wrong. Please try again.';
    return Panel(
      key: const ValueKey('admin-error'),
      child: EmptyState(
        message: message,
        icon: Icons.cloud_off_rounded,
        action: OutlinedButton.icon(
          onPressed: onRetry,
          icon: Icon(Icons.refresh_rounded, color: t.accent),
          label: const Text('Try again'),
        ),
      ),
    );
  }
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  bool danger = false,
}) async {
  final t = context.tokens;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(message),
      ),
      actions: [
        TextButton(
          key: const ValueKey('confirm-cancel'),
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('confirm-ok'),
          style: danger
              ? FilledButton.styleFrom(backgroundColor: t.danger)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Runs an admin action and shows the result (or the backend's message).
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  required String done,
}) async {
  try {
    await action();
    if (context.mounted) showAppSnack(context, done, kind: SnackKind.success);
    return true;
  } on ApiException catch (e) {
    if (context.mounted) {
      showAppSnack(context, e.message, kind: SnackKind.error);
    }
    return false;
  }
}

/// A number that is hidden for privacy: "Hidden (fewer than 5)" in calm grey
/// with an info icon whose tooltip says why — never a broken-looking value.
class HiddenValue extends StatelessWidget {
  const HiddenValue({
    super.key,
    this.text = hiddenLabel,
    this.minGroup = 5,
    this.fontSize = 15,
  });

  final String text;
  final int minGroup;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Tooltip(
      message: hiddenTip(minGroup),
      waitDuration: const Duration(milliseconds: 200),
      child: Row(
        key: const ValueKey('hidden-value'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              text,
              softWrap: true,
              style: TextStyle(
                color: t.textMuted,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.info_outline_rounded, size: fontSize + 2, color: t.info),
        ],
      ),
    );
  }
}

/// A round avatar with the person's initials.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.email,
    this.radius = 16,
  });

  final String name;
  final String? email;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return CircleAvatar(
      radius: radius,
      backgroundColor: t.accentSoft,
      child: Text(
        initialsOf(name, email),
        style: TextStyle(
          color: t.accent,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Refresh button + "Updated 14:05:31 · every 30 s". Calls [onRefresh]
/// every [every] by itself (the page keeps its filters and scroll position,
/// and shows the old numbers while the new ones load).
class LiveRefresh extends StatefulWidget {
  const LiveRefresh({
    super.key,
    required this.onRefresh,
    this.updatedAt,
    this.every = const Duration(seconds: 30),
  });

  final VoidCallback onRefresh;
  final DateTime? updatedAt;
  final Duration every;

  @override
  State<LiveRefresh> createState() => _LiveRefreshState();
}

class _LiveRefreshState extends State<LiveRefresh> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) {
      if (mounted) widget.onRefresh();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final at = widget.updatedAt;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: 'Updates by itself every ${widget.every.inSeconds} seconds.',
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sync_rounded, size: 15, color: t.textSubtle),
              const SizedBox(width: 4),
              Text(
                at == null
                    ? 'Live'
                    : 'Updated ${DateFormat('HH:mm:ss').format(at)}',
                key: const ValueKey('updated-at'),
                style: TextStyle(color: t.textSubtle, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        RefreshButton(onPressed: widget.onRefresh),
      ],
    );
  }
}

class RefreshButton extends StatelessWidget {
  const RefreshButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      key: const ValueKey('admin-refresh'),
      onPressed: onPressed,
      icon: const Icon(Icons.refresh_rounded, size: 18),
      label: const Text('Refresh'),
    );
  }
}
