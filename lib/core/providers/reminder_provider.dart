import 'dart:async';

import 'package:flutter/foundation.dart';

import '../mail/mail_sender.dart';
import '../services/mail_alert_service.dart';
import '../services/reminder_service.dart';
import '../utils/clock.dart';
import '../utils/dates.dart';
import 'learning_store.dart';

/// Shows the two daily reminders and sends the mail alerts while the app is
/// open. Whatever came due while it was closed is handled at the next start.
class ReminderProvider extends ChangeNotifier {
  ReminderProvider(this._store, {this.mailSender}) {
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => check());
    scheduleMicrotask(check);
  }

  /// Pause after a failed mail, so that a wrong password is not repeated
  /// every 30 seconds.
  static const retryAfter = Duration(minutes: 15);

  final LearningStore _store;

  /// Null where mail cannot be sent, as in a browser.
  final MailSender? mailSender;
  late final Timer _timer;
  bool _disposed = false;
  bool _sending = false;
  DateTime? _pausedUntil;

  /// The reminder on screen now.
  ReminderMessage? current;

  /// Result of the last mail, for the settings page.
  DateTime? lastMailAt;
  String? mailError;

  bool get canMail => mailSender != null;

  Future<void> check() async {
    if (_disposed) return;
    final slot = dueSlot(_store.settings, Clock.now());
    if (slot != null) {
      current = _store.buildReminder();
      notifyListeners();
      await _store.updateSettings(
        (s) => s.remindersShown['$slot'] = Clock.today().dayKey,
      );
    }
    await _sendAlerts();
  }

  Future<void> _sendAlerts() async {
    final mail = _store.settings.mail;
    final now = Clock.now();
    if (_disposed || _sending || !canMail || !mail.on || !mail.isComplete) {
      return;
    }
    if (_pausedUntil?.isAfter(now) ?? false) return;
    final alerts = _store.dueAlerts(now);
    if (alerts.isEmpty) return;
    if (await _send(MailMessage.from(alerts))) {
      if (!_disposed) await _store.markSent(alerts, now);
    } else {
      _pausedUntil = now.add(retryAfter);
    }
  }

  /// Sends a sample, so the learner sees that the mailbox works.
  Future<bool> sendTest() => _send(
    const MailMessage(
      subject: 'Lumora: mail alerts work',
      sections: [
        (
          key: 'test',
          title: 'Mail alerts are set up',
          lines: ['Lumora will write to this address from now on.'],
        ),
      ],
    ),
  );

  Future<bool> _send(MailMessage message) async {
    if (_sending) return false;
    _sending = true;
    try {
      await mailSender!.send(_store.settings.mail, message);
      lastMailAt = Clock.now();
      mailError = null;
      _pausedUntil = null;
      return true;
    } on MailException catch (e) {
      mailError = e.message;
      return false;
    } catch (e) {
      debugPrint('Mail failed: $e');
      mailError = 'The mail could not be sent.';
      return false;
    } finally {
      _sending = false;
      if (!_disposed) notifyListeners();
    }
  }

  void dismiss() {
    current = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer.cancel();
    super.dispose();
  }
}
