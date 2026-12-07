import 'package:flutter/material.dart';

import '../../../core/api/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../data/admin_api.dart';

final _slugRe = RegExp(r'^[a-z0-9-]{3,60}$');

List<String> _words(String text) =>
    text.split(',').map((w) => w.trim()).where((w) => w.isNotEmpty).toList();

/// Add or edit one content item. English title is required; Urdu and Roman
/// Urdu are optional (the app falls back to English). Returns the saved item.
class ContentFormDialog extends StatefulWidget {
  const ContentFormDialog({super.key, this.item, required this.save});

  /// null = a new item.
  final AdminContent? item;
  final Future<AdminContent> Function(ContentDraft draft) save;

  @override
  State<ContentFormDialog> createState() => _ContentFormDialogState();
}

class _ContentFormDialogState extends State<ContentFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _slug = TextEditingController(text: widget.item?.slug);
  late final _url = TextEditingController(text: widget.item?.url);
  late final _route = TextEditingController(text: widget.item?.appRoute);
  late final _minutes = TextEditingController(
    text: '${widget.item?.durationMinutes ?? 5}',
  );
  late final _tags = TextEditingController(text: widget.item?.tags.join(', '));
  late final _topics = TextEditingController(
    text: widget.item?.topics.join(', '),
  );
  late final _title = _langControllers(widget.item?.title);
  late final _description = _langControllers(widget.item?.description);
  late final _body = _langControllers(widget.item?.body);
  late String _type = widget.item?.type ?? contentTypes.first;
  late final Set<String> _levels = {...?widget.item?.targetLevels};
  late bool _active = widget.item?.isActive ?? true;
  bool _saving = false;
  String? _error;

  static Map<String, TextEditingController> _langControllers(
    Map<String, String>? v,
  ) => {
    for (final l in contentLanguages.keys)
      l: TextEditingController(text: v?[l]),
  };

  @override
  void dispose() {
    for (final c in [
      _slug,
      _url,
      _route,
      _minutes,
      _tags,
      _topics,
      ..._title.values,
      ..._description.values,
      ..._body.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> _values(Map<String, TextEditingController> c) => {
    for (final e in c.entries)
      if (e.value.text.trim().isNotEmpty) e.key: e.value.text.trim(),
  };

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final draft = ContentDraft(
      slug: _slug.text.trim(),
      type: _type,
      title: _values(_title),
      description: _values(_description),
      body: _values(_body),
      url: _url.text.trim().isEmpty ? null : _url.text.trim(),
      appRoute: _route.text.trim().isEmpty ? null : _route.text.trim(),
      durationMinutes: int.parse(_minutes.text.trim()),
      tags: _words(_tags.text),
      targetLevels: [
        for (final l in levelNames)
          if (_levels.contains(l)) l,
      ],
      topics: _words(_topics.text),
      isActive: _active,
    );
    try {
      final saved = await widget.save(draft);
      if (mounted) Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    }
  }

  Widget _langFields(
    String label,
    Map<String, TextEditingController> c, {
    bool required = false,
    int lines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final l in contentLanguages.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextFormField(
              key: ValueKey('content-${label.toLowerCase()}-${l.key}'),
              controller: c[l.key],
              minLines: lines,
              maxLines: lines == 1 ? 1 : lines + 3,
              textDirection: l.key == 'ur' ? TextDirection.rtl : null,
              decoration: InputDecoration(
                labelText:
                    '$label (${l.value})'
                    '${required && l.key == 'en' ? ' *' : ''}',
              ),
              validator: required && l.key == 'en'
                  ? (v) => (v ?? '').trim().isEmpty
                        ? 'An English title is needed.'
                        : null
                  : null,
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 820),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        editing ? 'Edit content' : 'Add content',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 300,
                            child: TextFormField(
                              key: const ValueKey('content-slug'),
                              controller: _slug,
                              decoration: const InputDecoration(
                                labelText: 'Short name (slug) *',
                                helperText:
                                    'a-z, 0-9 and -, e.g. box-breathing',
                              ),
                              validator: (v) =>
                                  _slugRe.hasMatch(v?.trim() ?? '')
                                  ? null
                                  : '3–60 of a-z, 0-9 or -',
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: DropdownButtonFormField<String>(
                              key: const ValueKey('content-type'),
                              isExpanded: true,
                              initialValue: _type,
                              decoration: const InputDecoration(
                                labelText: 'Type',
                              ),
                              items: [
                                for (final t in contentTypes)
                                  DropdownMenuItem(
                                    value: t,
                                    child: Text(
                                      t[0].toUpperCase() + t.substring(1),
                                    ),
                                  ),
                              ],
                              onChanged: (v) => setState(() => _type = v!),
                            ),
                          ),
                          SizedBox(
                            width: 140,
                            child: TextFormField(
                              key: const ValueKey('content-minutes'),
                              controller: _minutes,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Minutes',
                              ),
                              validator: (v) {
                                final n = int.tryParse(v?.trim() ?? '');
                                return n != null && n >= 1 && n <= 180
                                    ? null
                                    : '1–180';
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      _langFields('Title', _title, required: true),
                      _langFields('Description', _description, lines: 2),
                      _langFields('Text', _body, lines: 3),
                      TextFormField(
                        key: const ValueKey('content-url'),
                        controller: _url,
                        decoration: const InputDecoration(
                          labelText: 'Link (https://…, optional)',
                        ),
                        validator: (v) {
                          final t = v?.trim() ?? '';
                          return t.isEmpty || t.startsWith('https://')
                              ? null
                              : 'The link must start with https://';
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        key: const ValueKey('content-route'),
                        controller: _route,
                        decoration: const InputDecoration(
                          labelText: 'In-app screen (optional)',
                          helperText: 'e.g. breathing-478',
                        ),
                        validator: (v) {
                          final t = v?.trim() ?? '';
                          return t.isEmpty || _slugRe.hasMatch(t)
                              ? null
                              : '3–60 of a-z, 0-9 or -';
                        },
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        key: const ValueKey('content-tags'),
                        controller: _tags,
                        decoration: const InputDecoration(
                          labelText: 'Tags (comma separated)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        key: const ValueKey('content-topics'),
                        controller: _topics,
                        decoration: const InputDecoration(
                          labelText: 'Diary topics (comma separated)',
                          helperText:
                              'Suggested after a diary with these topics',
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Suggest for stress level',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final l in levelNames)
                            FilterChip(
                              key: ValueKey('content-level-$l'),
                              label: Text(l[0].toUpperCase() + l.substring(1)),
                              selected: _levels.contains(l),
                              onSelected: (on) => setState(
                                () => on ? _levels.add(l) : _levels.remove(l),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        key: const ValueKey('content-active'),
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Published (students can see it)'),
                        value: _active,
                        onChanged: (v) => setState(() => _active = v),
                      ),
                      if (_error != null)
                        Container(
                          key: const ValueKey('content-form-error'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.redBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(color: AppColors.redText),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const ValueKey('content-save'),
                      onPressed: _saving ? null : _submit,
                      child: Text(_saving ? 'Saving…' : 'Save'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
