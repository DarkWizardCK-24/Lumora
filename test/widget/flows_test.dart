import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/core/providers/session_provider.dart';
import 'package:lumora/ui/app.dart';
import 'package:lumora/ui/ui.dart';

import '../support/fake_mail_sender.dart';
import '../support/harness.dart';
import '../support/memory_storage.dart';

const phone = Size(390, 844);

void main() {
  setUpAll(loadFonts);

  testWidgets('book learning, tick it and undo a delete', (tester) async {
    final session = await demoSession(withData: false);
    final store = session.store!;
    await tester.showApp(session, size: phone);
    await tester.tap(find.byTooltip('Book learning').first);
    await tester.settle();
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'Learn recursion',
    );
    final submit = find.widgetWithText(FilledButton, 'Book learning');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.settle();
    final booking = store.bookings.all.single;
    expect(booking.title, 'Learn recursion');

    final tick = find.byType(TickCircle).first;
    await tester.ensureVisible(tick);
    await tester.settle();
    await tester.tap(tick);
    await tester.settle();
    expect(booking.isDone, isTrue);
    expect(store.minutesOn(Clock.today()), 45);

    await tester.tap(find.byTooltip('More actions').first);
    await tester.settle();
    await tester.tap(find.text('Delete'));
    await tester.settle();
    expect(store.bookings.all, isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.settle();
    expect(store.bookings.length, 1);
    await tester.closeApp();
  });

  testWidgets('quick tasks are due today', (tester) async {
    final session = await demoSession(withData: false);
    await tester.showApp(session, size: phone);
    await tester.goTo(AppSection.tasks);
    await tester.enterText(find.byType(TextField).first, 'Read chapter 2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.settle();
    final task = session.store!.tasks.all.single;
    expect(task.due, Clock.today());
    expect(find.text('Read chapter 2'), findsOneWidget);
    await tester.goTo(AppSection.today);
    expect(find.text('Next: Read chapter 2'), findsOneWidget);
    await tester.closeApp();
  });

  testWidgets('a target is set and opens with its milestones', (tester) async {
    final session = await demoSession(withData: false);
    await tester.showApp(session);
    await tester.goTo(AppSection.targets);
    await tester.tap(find.text('Set a target').first);
    await tester.settle();
    await tester.enterText(find.byType(TextField).first, 'Learn SQL');
    await tester.tap(find.widgetWithText(FilledButton, 'Set target'));
    await tester.settle();
    expect(find.text('Milestones'), findsOneWidget);
    expect(session.store!.targets.all.single.title, 'Learn SQL');
    await tester.closeApp();
  });

  testWidgets('notes save while typing and when leaving', (tester) async {
    final session = await demoSession(withData: false);
    await tester.showApp(session, size: phone);
    await tester.goTo(AppSection.notes);
    await tester.tap(find.byTooltip('New note'));
    await tester.settle();
    await tester.enterText(find.byType(TextField).first, 'My title');
    await tester.pump(const Duration(seconds: 1));
    final note = session.store!.notes.all.single;
    expect(note.title, 'My title');
    await tester.enterText(find.byType(TextField).last, 'Typed just now');
    await tester.tap(find.byTooltip('Back'));
    await tester.settle();
    expect(note.body, 'Typed just now');
    await tester.closeApp();
  });

  testWidgets('reviewing a deck reschedules its cards', (tester) async {
    final session = await demoSession();
    await tester.showApp(session, size: phone);
    await tester.goTo(AppSection.flashcards, 'd1');
    await tester.tap(find.text('Review'));
    await tester.settle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Show answer'));
      await tester.settle();
      await tester.tap(find.text('Good'));
      await tester.settle();
    }
    expect(find.text('Review finished'), findsOneWidget);
    expect(session.store!.dueCards(session.store!.decks['d1']!), isEmpty);
    await tester.closeApp();
  });

  testWidgets('a due reminder appears once', (tester) async {
    final session = await demoSession(withData: false);
    await tester.showApp(session, size: phone);
    expect(find.byTooltip('Dismiss reminder'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss reminder'));
    await tester.pump(const Duration(minutes: 2));
    await tester.settle();
    expect(find.byTooltip('Dismiss reminder'), findsNothing);
    await tester.closeApp();
  });

  testWidgets('every colour theme works in light and dark', (tester) async {
    final session = await demoSession();
    await tester.showApp(session);
    for (final accent in AccentTheme.values) {
      for (final mode in [AppearanceMode.light, AppearanceMode.dark]) {
        await session.store!.updateSettings(
          (s) => s
            ..accent = accent
            ..appearance = mode,
        );
        await tester.settle();
        expect(tester.takeException(), isNull);
      }
    }
    await tester.closeApp();
  });

  testWidgets('a new user starts at account creation', (tester) async {
    final session = await SessionProvider.open(MemoryStorage());
    for (final size in const [Size(320, 568), phone, Size(1440, 900)]) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(LumoraApp(session: session));
      await tester.settle();
      expect(find.text('Create your space'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('a list of steps is planned day by day', (tester) async {
    final session = await demoSession(withData: false);
    final store = session.store!;
    final target = Target(
      title: 'Learn SQL',
      start: Clock.today(),
      due: Clock.today().plusDays(2),
    );
    await store.targets.save(target);
    await tester.showApp(session, size: phone);
    await tester.goTo(AppSection.targets, target.id);
    final add = find.text('Add daily targets').last;
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.settle();
    await tester.tap(find.text('Plan day by day'));
    await tester.settle();
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'SELECT\n\nJOIN\nGROUP BY',
    );
    await tester.settle();
    final submit = find.text('Plan 3 steps');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.settle();
    expect(
      {for (final g in store.dailyGoals.all) g.title: g.date},
      {
        'SELECT': Clock.today(),
        'JOIN': Clock.today().plusDays(1),
        'GROUP BY': Clock.today().plusDays(2),
      },
    );
    await tester.goTo(AppSection.today);
    expect(find.text('SELECT'), findsOneWidget);
    expect(find.text('JOIN'), findsNothing);
    await tester.closeApp();
  });

  testWidgets('a mailbox turns on only after a test mail', (tester) async {
    final session = await demoSession(withData: false);
    final sender = FakeMailSender()..error = 'Refused';
    await tester.showApp(session, mailSender: sender);
    await tester.goTo(AppSection.settings);
    final connect = find.widgetWithText(OutlinedButton, 'Connect');
    await tester.ensureVisible(connect);
    await tester.tap(connect);
    await tester.settle();
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'me@example.com');
    await tester.enterText(fields.at(1), 'abcd efgh ijkl mnop');
    final submit = find.text('Connect and send a test');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.settle();
    final mail = session.store!.settings.mail;
    expect(find.text('Refused'), findsWidgets);
    expect(mail.on, isFalse);

    sender.error = null;
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.settle();
    expect(mail.on, isTrue);
    expect(mail.password, 'abcdefghijklmnop');
    expect(mail.sendTo, 'asha@example.com');
    expect(sender.sent.single.subject, 'Lumora: mail alerts work');
    await tester.closeApp();
  });
}
