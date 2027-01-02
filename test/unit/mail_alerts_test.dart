import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumora/core/mail/mail_sender.dart';
import 'package:lumora/core/mail/smtp_mail_sender.dart';
import 'package:lumora/core/providers/reminder_provider.dart';
import 'package:lumora/ui/ui.dart';

import '../support/fake_mail_sender.dart';
import '../support/memory_storage.dart';

/// Just enough of a mail server to receive one message.
Future<(ServerSocket, StringBuffer)> fakeServer({bool refuse = false}) async {
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final received = StringBuffer();
  server.listen((client) {
    var data = false;
    var signInSteps = 0;
    client.write('220 test ESMTP\r\n');
    client
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
          received.writeln(line);
          if (data) {
            if (line == '.') {
              data = false;
              client.write('250 OK\r\n');
            }
            return;
          }
          final command = line.split(' ').first.toUpperCase();
          switch (command) {
            case 'EHLO':
              client.write('250-test\r\n250 AUTH PLAIN LOGIN\r\n');
            case 'DATA':
              data = true;
              client.write('354 go on\r\n');
            case 'QUIT':
              client.write('221 bye\r\n');
              client.close();
            case 'AUTH':
              signInSteps = 0;
              client.write('334 VXNlcm5hbWU6\r\n');
            case 'MAIL' || 'RCPT' || 'RSET' || 'NOOP':
              client.write('250 OK\r\n');
            default:
              // The user name, then the password of AUTH LOGIN.
              client.write(
                ++signInSteps == 1
                    ? '334 UGFzc3dvcmQ6\r\n'
                    : refuse
                    ? '535 wrong password\r\n'
                    : '235 welcome\r\n',
              );
          }
        }, onError: (_) {});
  });
  return (server, received);
}

void main() {
  final today = DateTime(2027, 1, 14); // a Thursday
  late LearningStore store;
  DateTime at(int hour, [int day = 0]) =>
      today.plusDays(day).add(Duration(hours: hour));

  setUp(() {
    Clock.source = () => at(10);
    store = LearningStore(MemoryRecordStore());
  });

  MailSettings mailbox(int port) => MailSettings(
    on: true,
    host: '127.0.0.1',
    port: port,
    address: 'me@example.com',
    password: 'secret',
    sendTo: 'you@example.com',
  );

  List<String> due(DateTime now) => [
    for (final a in store.dueAlerts(now)) a.key.split('-').first,
  ];

  Target target({int dueIn = 30}) =>
      Target(title: 'Python <3', start: today, due: today.plusDays(dueIn));

  test('an empty day sends nothing', () {
    expect(due(at(7)), isEmpty);
    expect(due(at(9)), isEmpty);
    expect(due(at(21)), isEmpty);
  });

  test('open tasks: plan in the morning, check in the evening', () async {
    final task = Task(title: 'Quiz', due: today);
    await store.tasks.save(task);
    expect(due(at(7)), isEmpty);
    expect(due(at(9)), ['morning']);
    expect(due(at(21)), ['evening']);
    await store.toggleTask(task);
    expect(due(at(21)), ['dayDone']);
  });

  test('results, deadlines and late targets', () async {
    final t = target(dueIn: 3);
    final topic = Topic(targetId: t.id, title: 'Loops', day: today);
    await store.targets.save(t);
    await store.topics.save(topic);
    expect(due(at(9)).where((k) => k == 'due').length, 1);
    final morning = store
        .dueAlerts(at(9))
        .firstWhere((a) => a.key.startsWith('morning'));
    expect(morning.lines, ['Topic: Loops (Python <3)']);
    await store.toggleTopic(topic);
    // One mail per topic is a lot, so this alert starts switched off.
    expect(due(at(10)), isNot(contains('topicDone')));
    await store.updateSettings((s) => s.mail.alerts.add(MailAlert.topicDone));
    expect(due(at(10)), contains('topicDone'));
    await store.toggleTarget(t);
    expect(due(at(10)), contains('targetDone'));
    // The app was closed: the news still arrives, but not a week later.
    expect(due(at(10, 2)), contains('targetDone'));
    expect(due(at(10, 7)), isNot(contains('targetDone')));
  });

  test('the weekly summary comes on Sunday evening or soon after', () async {
    expect(due(at(12, 3)), isNot(contains('weekly')));
    final sunday = store.dueAlerts(at(21, 3)).map((a) => a.key);
    final monday = store.dueAlerts(at(9, 4)).map((a) => a.key);
    expect(sunday, contains('weekly-2027-01-11'));
    expect(monday, contains('weekly-2027-01-11'));
    expect(due(at(9, 7)), isNot(contains('weekly')));
  });

  test('switched off alerts stay quiet, sent ones are not repeated', () async {
    await store.tasks.save(Task(title: 'Quiz', due: today));
    await store.markSent(store.dueAlerts(at(9)), at(9));
    expect(due(at(9)), isEmpty);
    await store.updateSettings(
      (s) => s.mail.alerts.remove(MailAlert.eveningCheck),
    );
    expect(due(at(21)), isEmpty);
    final saved = MailSettings.fromJson(store.settings.mail.toJson());
    expect(saved.alerts, isNot(contains(MailAlert.eveningCheck)));
    expect(saved.sent.keys.single, startsWith('morning-'));
  });

  test('a failed mail is kept and retried after a pause', () async {
    await store.tasks.save(Task(title: 'Quiz', due: today));
    await store.updateSettings(
      (s) => s.mail
        ..on = true
        ..host = 'x'
        ..address = 'a'
        ..password = 'b'
        ..sendTo = 'c',
    );
    final sender = FakeMailSender()..error = 'No connection';
    final reminders = ReminderProvider(store, mailSender: sender);
    addTearDown(reminders.dispose);
    await reminders.check();
    await reminders.check();
    expect(sender.attempts, 1);
    expect(reminders.mailError, 'No connection');
    sender.error = null;
    Clock.source = () => at(11);
    await reminders.check();
    await reminders.check();
    expect(sender.sent.length, 1);
    expect(reminders.mailError, isNull);
  });

  test('user text is escaped in the HTML mail', () async {
    await store.targets.save(target(dueIn: 1));
    final html = MailMessage.from(store.dueAlerts(at(9))).html;
    expect(html, contains('Python &lt;3'));
    expect(html, isNot(contains('Python <3')));
  });

  group('SMTP', () {
    const message = MailMessage(
      subject: 'Lumora: hello',
      sections: [
        (key: 'k', title: 'Hello', lines: ['One line']),
      ],
    );

    test('delivers the message to a server', () async {
      final (server, received) = await fakeServer();
      addTearDown(server.close);
      await const SmtpMailSender(allowInsecure: true)
          .send(mailbox(server.port), message);
      final text = received.toString();
      expect(text, contains('you@example.com'));
      expect(
        text,
        contains(RegExp('subject: Lumora: hello', caseSensitive: false)),
      );
    });

    test('never sends the password without encryption', () async {
      final (server, received) = await fakeServer();
      addTearDown(server.close);
      await expectLater(
        const SmtpMailSender().send(mailbox(server.port), message),
        throwsA(isA<MailException>()),
      );
      expect(received.toString(), isNot(contains('AUTH')));
    });

    test('explains a refused password and a missing server', () async {
      final (server, _) = await fakeServer(refuse: true);
      const sender = SmtpMailSender(allowInsecure: true);
      await expectLater(
        sender.send(mailbox(server.port), message),
        throwsA(
          isA<MailException>().having(
            (e) => e.message,
            'message',
            contains('app password'),
          ),
        ),
      );
      final port = server.port;
      await server.close();
      await expectLater(
        sender.send(mailbox(port), message),
        throwsA(isA<MailException>()),
      );
    });
  });
}
