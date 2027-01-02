import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mailer/mailer.dart' as smtp;
import 'package:mailer/mailer.dart' hide send;
import 'package:mailer/smtp_server.dart';

import '../models/mail_settings.dart';
import '../services/mail_alert_service.dart';
import 'mail_sender.dart';

MailSender? createMailSender() => const SmtpMailSender();

/// Sends through the learner's own mailbox. The connection is always
/// encrypted, except in tests against a local server.
class SmtpMailSender implements MailSender {
  const SmtpMailSender({this.allowInsecure = false});

  @visibleForTesting
  final bool allowInsecure;

  @override
  Future<void> send(MailSettings settings, MailMessage message) async {
    final server = SmtpServer(
      settings.host,
      port: settings.port,
      ssl: settings.port == 465,
      allowInsecure: allowInsecure,
      username: settings.address,
      password: settings.password,
    );
    try {
      await smtp.send(
        Message()
          ..from = Address(settings.address, 'Lumora')
          ..recipients.add(settings.sendTo)
          ..subject = message.subject
          ..text = message.text
          ..html = message.html,
        server,
        timeout: const Duration(seconds: 20),
      );
    } on SmtpClientAuthenticationException {
      throw const MailException(
        'The mail service refused the sign-in. Check the address and use an '
        'app password, not your normal password.',
      );
    } on SocketException {
      throw const MailException(
        'The mail server could not be reached. Check your internet connection.',
      );
    } on TimeoutException {
      throw const MailException('The mail server did not answer in time.');
    } on HandshakeException {
      throw const MailException(
        'No secure connection to the mail server. Check the server and port.',
      );
    } on SmtpUnsecureException {
      throw const MailException('The mail server offers no secure connection.');
    } on MailerException catch (e) {
      debugPrint('Mail failed: $e');
      throw const MailException(
        'The mail server did not accept the message. Check both addresses.',
      );
    }
  }
}
