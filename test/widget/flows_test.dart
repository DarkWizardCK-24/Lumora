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

  testWidgets('a target is set with its topics, two a day', (tester) async {
    final session = await demoSession(withData: false);
    await tester.showApp(session);
    await tester.goTo(AppSection.targets);
    await tester.tap(find.text('Set a target').first);
    await tester.settle();
    final fields = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Learn SQL');
    await tester.tapOn(find.text('1 week'));
    await tester.enterText(fields.at(1), 'SELECT\n- JOIN\n\nGROUP BY');
    await tester.tapOn(find.text('2 a day'));
    expect(
      find.text('3 topics, covered by tomorrow, 6 days to spare.'),
      findsOneWidget,
    );
    await tester.tapOn(find.widgetWithText(FilledButton, 'Set target'));
    final store = session.store!, target = store.targets.all.single;
    final today = Clock.today();
    expect(target.title, 'Learn SQL');
    expect(target.due, today.plusDays(7));
    expect(
      {for (final t in store.topics.all) t.title: t.day},
      {'SELECT': today, 'JOIN': today, 'GROUP BY': today.plusDays(1)},
    );
    expect(find.text('0 of 3 topics covered'), findsOneWidget);
    await tester.closeApp();
  });

  testWidgets('a topic holds note, code and checklist', (tester) async {
    final session = await demoSession(withData: false);
    final store = session.store!;
    final target = Target(
      title: 'Learn SQL',
      start: Clock.today(),
      due: Clock.today().plusDays(5),
    );
    await store.targets.save(target);
    await store.addTopics(target, ['SELECT', 'JOIN']);
    final topic = store.topicsOf(target).first;
    await tester.showApp(session, size: phone);
    await tester.tapOn(find.text('SELECT').first);
    expect(find.text('Topic 1 of 2  ·  Learn SQL'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Reads rows');
    await tester.pump(const Duration(seconds: 1));
    expect(store.noteOfTopic(topic)!.body, 'Reads rows');

    await tester.tapOn(find.text('Write code'));
    await tester.enterText(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byType(TextField),
          )
          .last,
      'SELECT 1;',
    );
    await tester.tapOn(find.text('Save code'));
    expect(store.attachmentsOf(topic.id).single.code, 'SELECT 1;');

    final step = find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          w.decoration?.hintText == 'Add a step and press Enter',
    );
    await tester.ensureVisible(step);
    await tester.enterText(step, 'Read\nPractise\n');
    await tester.settle();
    expect(topic.checklist.map((i) => i.text), ['Read', 'Practise']);
    for (final text in ['Read', 'Practise']) {
      await tester.tapOn(
        find.byWidgetPredicate((w) => w is TickCircle && w.label == text),
      );
    }
    expect(find.text('Every step is done.'), findsOneWidget);
    await tester.tap(find.text('Mark as covered'));
    await tester.settle();
    expect(topic.isDone, isTrue);
    expect(find.text('Covered. Next: JOIN'), findsOneWidget);
    await tester.closeApp();
  });

  testWidgets('a step is renamed, moved and brought back', (tester) async {
    final session = await demoSession(withData: false);
    final store = session.store!;
    final target = Target(
      title: 'Learn SQL',
      start: Clock.today(),
      due: Clock.today().plusDays(5),
      checklist: [for (final t in 'abc'.split('')) CheckItem(text: 'step $t')],
    );
    List<String> steps() => [for (final i in target.checklist) i.text];
    await store.targets.save(target);
    await tester.showApp(session);
    await tester.goTo(AppSection.targets, target.id);

    await tester.tapOn(find.text('step b'));
    await tester.enterText(
      find.byWidgetPredicate(
        (w) => w is TextField && w.controller?.text == 'step b',
      ),
      'step B',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.settle();
    expect(steps(), ['step a', 'step B', 'step c']);

    await tester.tapOn(find.byTooltip('Remove step').first);
    expect(steps(), ['step B', 'step c']);
    await tester.tap(find.text('Undo'));
    await tester.settle();
    expect(steps(), ['step a', 'step B', 'step c']);

    final handle = find.byIcon(Icons.drag_indicator_rounded).first;
    final drag = await tester.startGesture(tester.getCenter(handle));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 12));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.settle();
    expect(steps(), ['step B', 'step c', 'step a']);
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
