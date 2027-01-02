import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/core/mail/mail_sender.dart';
import 'package:lumora/core/providers/session_provider.dart';
import 'package:lumora/core/security/account.dart';
import 'package:lumora/core/security/key_vault.dart';
import 'package:lumora/ui/app.dart';
import 'package:lumora/ui/ui.dart';

import 'demo_data.dart';
import 'fake_mail_sender.dart';
import 'memory_storage.dart';

/// Loads the real fonts, so text has its true width.
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest) {
    final loader = FontLoader(family['family']);
    for (final font in family['fonts']) {
      loader.addFont(rootBundle.load(font['asset']));
    }
    await loader.load();
  }
}

/// A signed-in session on in-memory storage, without the slow key stretching.
Future<SessionProvider> demoSession({bool withData = true}) async {
  Clock.source = () => demoNow;
  const key = WrappedKey(salt: [], iterations: 1, box: []);
  final store = LearningStore(MemoryRecordStore());
  if (withData) await addDemoData(store);
  return await SessionProvider.open(MemoryStorage())
    ..account = Account(
      id: 'demo',
      email: 'asha@example.com',
      name: 'Asha Rao',
      passwordKey: key,
      recoveryKey: key,
    )
    ..store = store;
}

extension AppTester on WidgetTester {
  /// Shows the app in a window of [size] and waits for the animations.
  Future<void> showApp(
    SessionProvider session, {
    Size size = const Size(1440, 900),
    double pixelRatio = 1,
    MailSender? mailSender,
  }) async {
    view
      ..devicePixelRatio = pixelRatio
      ..physicalSize = size * pixelRatio;
    addTearDown(view.reset);
    await pumpWidget(
      LumoraApp(session: session, mailSender: mailSender ?? FakeMailSender()),
    );
    await settle();
  }

  Future<void> settle() => pumpAndSettle(const Duration(milliseconds: 100));

  NavProvider get nav =>
      Provider.of(element(find.byType(Scaffold).first), listen: false);

  Future<void> goTo(AppSection section, [String? detailId]) async {
    detailId == null ? nav.goTo(section) : nav.open(section, detailId);
    await settle();
  }

  /// Scrolls to [finder], taps it and waits.
  Future<void> tapOn(Finder finder) async {
    await ensureVisible(finder);
    await settle();
    await tap(finder);
    await settle();
  }

  /// Removes the app, which also stops its reminder timer.
  Future<void> closeApp() async {
    await pumpWidget(const SizedBox());
    await pump(const Duration(seconds: 1));
  }
}
