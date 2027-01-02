// Renders the real app with sample data and writes PNG files.
//
//   flutter test tool/screenshots_test.dart
//   python tool/make_mockups.py
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/core/providers/session_provider.dart';
import 'package:lumora/ui/ui.dart';

import '../test/support/harness.dart';
import '../test/support/memory_storage.dart';

const _folder = 'docs/screenshots';

const _devices = {
  'desktop': (size: Size(1440, 900), ratio: 1.5),
  'tablet': (size: Size(820, 1180), ratio: 1.5),
  'mobile': (size: Size(390, 844), ratio: 2.0),
};

const _pages = <String, (AppSection, String?)>{
  'today': (AppSection.today, null),
  'calendar': (AppSection.calendar, null),
  'tasks': (AppSection.tasks, null),
  'targets': (AppSection.targets, null),
  'target-detail': (AppSection.targets, 'python'),
  'topic': (AppSection.targets, 'functions'),
  'notes': (AppSection.notes, null),
  'flashcards': (AppSection.flashcards, null),
  'coding': (AppSection.coding, null),
  'progress': (AppSection.progress, null),
  'settings': (AppSection.settings, null),
  'more': (AppSection.more, null),
};

/// Saves the whole window, with any dialog on top.
Future<void> _capture(WidgetTester tester, String name) async {
  final view = tester.binding.renderViews.first;
  // ignore: invalid_use_of_protected_member
  final layer = view.layer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_folder/$name.png').writeAsBytes(data!.buffer.asUint8List());
  });
}

Future<void> _loadLogo(WidgetTester tester) async {
  await tester.runAsync(
    () => precacheImage(
      const AssetImage('assets/branding/logo.png'),
      tester.element(find.byType(Scaffold).first),
    ),
  );
  await tester.settle();
}

/// Fills in a new target without saving it.
Future<void> _showTargetForm(WidgetTester tester) async {
  final label = find.text('Set a target');
  await tester.tap(
    label.evaluate().isEmpty ? find.byTooltip('Set a target') : label,
  );
  await tester.settle();
  final fields = find.descendant(
    of: find.byWidgetPredicate((w) => w is BottomSheet || w is Dialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), 'Learn SQL for work');
  await tester.enterText(
    fields.at(1),
    'SELECT and WHERE\nSorting and limits\nJoins\nGROUP BY\nSubqueries',
  );
  await tester.settle();
}

void main() {
  setUpAll(() async {
    await loadFonts();
    await Directory(_folder).create(recursive: true);
  });

  _devices.forEach((device, d) {
    testWidgets(device, (tester) async {
      // Desktop controls are denser than touch controls.
      if (device == 'desktop') {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      }
      final session = await demoSession();
      if (device == 'mobile') {
        // Room for the status bar that the mock-ups draw.
        tester.view.padding = FakeViewPadding(top: 40 * d.ratio);
      }
      await tester.showApp(session, size: d.size, pixelRatio: d.ratio);
      await _loadLogo(tester);
      for (final MapEntry(key: name, value: (section, id)) in _pages.entries) {
        if (section == AppSection.more && device != 'mobile') continue;
        if (device == 'tablet' && name != 'today' && name != 'calendar') {
          continue;
        }
        await tester.goTo(section, id);
        await _capture(tester, '$device-$name');
      }
      if (device != 'tablet') {
        await tester.goTo(AppSection.targets);
        await _showTargetForm(tester);
        await _capture(tester, '$device-new-target');
        await tester.tap(find.byTooltip('Close'));
        await tester.settle();
      }
      await session.store!.updateSettings(
        (s) => s.appearance = AppearanceMode.dark,
      );
      await tester.goTo(AppSection.today);
      await _capture(tester, '$device-today-dark');
      await tester.closeApp();
      debugDefaultTargetPlatformOverride = null;
    });
  });

  testWidgets('sign-in', (tester) async {
    final d = _devices['desktop']!;
    final session = await SessionProvider.open(MemoryStorage());
    await tester.showApp(session, size: d.size, pixelRatio: d.ratio);
    await _loadLogo(tester);
    await _capture(tester, 'desktop-sign-in');
  });
}
