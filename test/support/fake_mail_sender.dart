import 'package:lumora/core/mail/mail_sender.dart';
import 'package:lumora/core/services/services.dart';
import 'package:lumora/core/models/models.dart';

/// Collects mails instead of sending them. Fails while [error] is set.
class FakeMailSender implements MailSender {
  final List<MailMessage> sent = [];
  String? error;
  int attempts = 0;

  @override
  Future<void> send(MailSettings settings, MailMessage message) async {
    attempts++;
    if (error case final e?) throw MailException(e);
    sent.add(message);
  }
}
