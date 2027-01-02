import 'entity.dart';

/// Mail services with a known server. All of them need an app password.
enum MailProvider {
  gmail('Gmail', 'smtp.gmail.com', 465),
  yahoo('Yahoo', 'smtp.mail.yahoo.com', 465),
  icloud('iCloud', 'smtp.mail.me.com', 587),
  zoho('Zoho', 'smtp.zoho.com', 465),
  custom('Other', '', 465);

  const MailProvider(this.label, this.host, this.port);
  final String label;
  final String host;
  final int port;
}

/// Everything that can trigger a mail.
enum MailAlert {
  morningPlan('Morning plan', 'What you booked and planned for today'),
  eveningCheck('Evening check', 'What is still open today'),
  dayDone('Day completed', 'Every session, topic and task is done'),
  topicDone('Topic covered', 'One mail for every topic you finish'),
  targetDone('Target finished', 'As soon as you finish a target'),
  dueSoon('Deadline close', '3 days before, 1 day before and on the day'),
  runningLate('Running late', 'Once a week while a target is behind'),
  weekly('Weekly summary', 'Sunday evening: hours, streak and targets');

  const MailAlert(this.label, this.hint);
  final String label;
  final String hint;
}

/// The mailbox that sends the alerts, and which alerts are on.
class MailSettings {
  MailSettings({
    this.on = false,
    this.provider = MailProvider.gmail,
    this.host = '',
    this.port = 465,
    this.address = '',
    this.password = '',
    this.sendTo = '',
    Set<MailAlert>? alerts,
    Map<String, String>? sent,
  }) : alerts = alerts ?? {...MailAlert.values}
         ..remove(MailAlert.topicDone),
       sent = sent ?? {};

  factory MailSettings.fromJson(Json j) => MailSettings(
    on: j['on'] ?? false,
    provider: enumByName(
      MailProvider.values,
      j['provider'],
      MailProvider.gmail,
    ),
    host: j['host'] ?? '',
    port: j['port'] ?? 465,
    address: j['address'] ?? '',
    password: j['password'] ?? '',
    sendTo: j['sendTo'] ?? '',
    alerts: {
      for (final a in MailAlert.values)
        if ((j['alerts'] as List? ?? const []).contains(a.name)) a,
    },
    sent: Map<String, String>.from(j['sent'] ?? {}),
  );

  bool on;
  MailProvider provider;
  String host;
  int port;

  /// The sending mailbox, also its user name.
  String address;

  /// An app password. It is stored in the encrypted vault only.
  String password;
  String sendTo;
  final Set<MailAlert> alerts;

  /// Key of every alert already sent, with the day it was sent on.
  final Map<String, String> sent;

  bool get isComplete =>
      host.isNotEmpty &&
      address.isNotEmpty &&
      password.isNotEmpty &&
      sendTo.isNotEmpty;

  Json toJson() => {
    'on': on,
    'provider': provider.name,
    'host': host,
    'port': port,
    'address': address,
    'password': password,
    'sendTo': sendTo,
    'alerts': [for (final a in alerts) a.name],
    'sent': sent,
  };
}
