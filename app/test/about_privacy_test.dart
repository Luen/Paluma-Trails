import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paluma_trails/src/about_screen.dart';

import 'support/bundle_fixture.dart';

void main() {
  testWidgets('About states the privacy summary offline and links the policy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: AboutScreen(bundle: testBundle())),
    );
    await tester.scrollUntilVisible(find.text('Privacy policy'), 400);

    expect(
      find.textContaining('No accounts, analytics, ads or tracking'),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.text('Privacy policy'),
        matching: find.byWidgetPredicate((widget) => widget is TextButton),
      ),
      findsOneWidget,
    );
  });

  test('the linked policy page ships with the web build', () {
    expect(File('web/privacy.html').existsSync(), isTrue);
  });
}
