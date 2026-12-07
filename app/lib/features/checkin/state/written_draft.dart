import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Write instead" state of one question (MASTER-PLAN §9.3 "second use").
class WrittenDraft {
  const WrittenDraft({
    this.open = false,
    this.text = '',
    this.suggested,
    this.changing = false,
    this.loading = false,
    this.saved = false,
  });

  final bool open;
  final String text;

  /// Option 1–5 from our text model (only a suggestion).
  final int? suggested;

  /// The student chose "Change" (or there is no suggestion): the next tap on
  /// an option is saved together with the written words.
  final bool changing;
  final bool loading;
  final bool saved;

  bool get hasText => text.trim().isNotEmpty;

  WrittenDraft copyWith({
    bool? open,
    String? text,
    int? Function()? suggested,
    bool? changing,
    bool? loading,
    bool? saved,
  }) => WrittenDraft(
    open: open ?? this.open,
    text: text ?? this.text,
    suggested: suggested != null ? suggested() : this.suggested,
    changing: changing ?? this.changing,
    loading: loading ?? this.loading,
    saved: saved ?? this.saved,
  );
}

/// question id → draft. Lives as long as the check-in screens.
class WrittenDrafts extends Notifier<Map<String, WrittenDraft>> {
  @override
  Map<String, WrittenDraft> build() => {};

  WrittenDraft of(String qid) => state[qid] ?? const WrittenDraft();

  void update(String qid, WrittenDraft Function(WrittenDraft d) change) =>
      state = {...state, qid: change(of(qid))};

  /// New text means any old suggestion no longer fits it.
  void setText(String qid, String text) => update(
    qid,
    (d) => d.copyWith(
      text: text,
      suggested: () => null,
      changing: false,
      saved: false,
    ),
  );
}

final writtenDraftsProvider =
    NotifierProvider<WrittenDrafts, Map<String, WrittenDraft>>(
      WrittenDrafts.new,
    );
