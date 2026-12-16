import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Only public links use the external opener. A handoff never leaves the tab.
File _repoFile(String fromAdmin, String fromRoot) {
  final local = File(fromAdmin);
  return local.existsSync() ? local : File(fromRoot);
}

void main() {
  group('support stays local and the public web opener is protected', () {
    test('support never hands off into browser navigation or storage', () {
      for (final path in [
        'console/support_action.dart',
        'console/support_visit_page.dart',
        'data/support_access.dart',
      ]) {
        final src = _repoFile(
          'lib/src/$path',
          'apps/admin/lib/src/$path',
        ).readAsStringSync();
        for (final forbidden in [
          '#support=',
          'window.open',
          'openExternalUrl',
          'supportUrlOpenerProvider',
          'localStorage',
          'sessionStorage',
          'SharedPreferences',
        ]) {
          expect(src, isNot(contains(forbidden)), reason: path);
        }
      }
    });
    final web = _repoFile(
      'lib/src/util/external_link_web.dart',
      'apps/admin/lib/src/util/external_link_web.dart',
    );

    test('the web opener exists', () {
      expect(
        web.existsSync(),
        isTrue,
        reason: 'the web opener seam is missing',
      );
    });

    test('window.open passes noopener and noreferrer', () {
      final src = web.readAsStringSync();
      // The exact protected call — a bare two-arg window.open must never return.
      expect(
        src.contains("html.window.open(url, '_blank', 'noopener,noreferrer')"),
        isTrue,
        reason: 'external tabs must be opened with noopener,noreferrer',
      );
      expect(
        RegExp(r"window\.open\(\s*url\s*,\s*'_blank'\s*\)").hasMatch(src),
        isFalse,
        reason: 'a bare _blank window.open leaks a usable opener (tabnabbing)',
      );
    });

    test('the opener seam never persists or query-strings the token', () {
      final src = web.readAsStringSync();
      expect(src.contains('localStorage'), isFalse);
      expect(src.contains('sessionStorage'), isFalse);
      expect(src.contains('?token'), isFalse);
    });
  });
}
