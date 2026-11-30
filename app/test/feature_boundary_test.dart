import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every feature may import only lib/core/, packages and its own files —
/// never lib/host/ and never another feature. Then each feature folder can be
/// copied into Umayya's app unchanged.
void main() {
  test('features depend only on lib/core and themselves', () {
    final featuresDir = Directory('lib/features');
    final problems = <String>[];
    final importRe = RegExp(
      r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
      multiLine: true,
    );

    for (final feature in featuresDir.listSync().whereType<Directory>()) {
      final name = feature.uri.pathSegments.where((s) => s.isNotEmpty).last;
      for (final file in feature.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        final source = file.readAsStringSync();
        for (final m in importRe.allMatches(source)) {
          final target = m.group(1)!;
          final resolved = target.startsWith('package:mindease/')
              ? 'lib/${target.substring('package:mindease/'.length)}'
              : (target.contains(':')
                    ? null // dart: or another package
                    : File(file.parent.uri.resolve(target).toFilePath()).path
                          .replaceAll('\\', '/'));
          if (resolved == null) continue;
          final rel = resolved.contains('lib/')
              ? resolved.substring(resolved.indexOf('lib/'))
              : resolved;
          final ok =
              rel.startsWith('lib/core/') ||
              rel.startsWith('lib/features/$name/');
          if (!ok) problems.add('${file.path} imports $target');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
