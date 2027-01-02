import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/ui/ui.dart';

import '../support/harness.dart';

/// Opens every section in every window size. An overflow fails the test.
void main() {
  setUpAll(loadFonts);

  const sizes = {
    'small phone': Size(320, 568),
    'phone': Size(390, 844),
    'phone on its side': Size(844, 390),
    'tablet': Size(800, 1180),
    'laptop': Size(1180, 760),
    'desktop': Size(1920, 1080),
  };
  const details = {
    AppSection.targets: ['python', 'functions'],
    AppSection.flashcards: ['d1'],
  };

  Future<void> visitAll(WidgetTester tester) async {
    for (final section in AppSection.values) {
      await tester.goTo(section);
      expect(tester.takeException(), isNull, reason: section.name);
      for (final detail in details[section] ?? const <String>[]) {
        await tester.goTo(section, detail);
        expect(tester.takeException(), isNull, reason: '$section $detail');
      }
    }
  }

  sizes.forEach((name, size) {
    testWidgets(
      '$name with data',
      (tester) async {
        await tester.showApp(await demoSession(), size: size);
        await visitAll(tester);
        await tester.closeApp();
      },
      variant: const TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.windows,
      }),
    );
  });

  testWidgets('phone without data', (tester) async {
    await tester.showApp(
      await demoSession(withData: false),
      size: sizes['phone']!,
    );
    await visitAll(tester);
    await tester.closeApp();
  });

  testWidgets('phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.showApp(await demoSession(), size: sizes['phone']!);
    await visitAll(tester);
    await tester.closeApp();
  });
}
