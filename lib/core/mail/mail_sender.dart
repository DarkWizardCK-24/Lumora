import '../models/mail_settings.dart';
import '../services/mail_alert_service.dart';

export 'mail_sender_stub.dart' if (dart.library.io) 'smtp_mail_sender.dart';

/// A mail that could not be sent, with a message that can be shown as it is.
class MailException implements Exception {
  const MailException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract interface class MailSender {
  Future<void> send(MailSettings settings, MailMessage message);
}
