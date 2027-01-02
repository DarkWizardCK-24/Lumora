import 'dart:math';

import '../data/collection.dart';
import '../data/record_store.dart';
import '../utils/clock.dart';
import '../utils/ids.dart';
import 'account.dart';
import 'key_vault.dart';

/// A sign-in problem with a message that can be shown as it is.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

typedef OpenedAccount = ({Account account, List<int> key});

/// Local accounts. Nothing here talks to a network.
class AuthService {
  AuthService(RecordStore records)
    : _accounts = Collection('account', Account.fromJson, records, () {}) {
    _accounts.load(records.readAll());
  }

  static const attemptsBeforeLock = 5;
  static const minPasswordLength = 8;
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final Collection<Account> _accounts;

  bool get hasAccounts => _accounts.length > 0;

  /// Filled in on the sign-in page when there is only one account.
  String? get onlyEmail =>
      _accounts.length == 1 ? _accounts.all.first.email : null;

  Account? _find(String email) {
    final wanted = email.trim().toLowerCase();
    return _accounts.all.where((a) => a.email == wanted).firstOrNull;
  }

  Future<({OpenedAccount opened, String recoveryKey})> create({
    required String name,
    required String email,
    required String password,
  }) async {
    final address = email.trim().toLowerCase();
    if (name.trim().isEmpty) throw const AuthException('Enter your name.');
    if (!_emailPattern.hasMatch(address)) {
      throw const AuthException('Enter a valid email address.');
    }
    _checkPassword(password);
    if (_find(address) != null) {
      throw const AuthException(
        'This device already has an account with that email. Sign in instead.',
      );
    }
    final key = KeyVault.randomBytes(32);
    final recovery = KeyVault.newRecoveryKey();
    final account = Account(
      id: newId(),
      email: address,
      name: name.trim(),
      passwordKey: await _wrapPassword(key, password),
      recoveryKey: await _wrapRecovery(key, recovery),
    );
    await _accounts.save(account);
    return (opened: (account: account, key: key), recoveryKey: recovery);
  }

  Future<OpenedAccount> signIn(String email, String password) async {
    final account = _find(email);
    if (account == null) {
      throw const AuthException('No account on this device uses that email.');
    }
    final key = await _attempt(
      account,
      () => KeyVault.unwrap(account.passwordKey, password),
      'Wrong password.',
    );
    return (account: account, key: key);
  }

  /// Sets a new password with the recovery key, which is then replaced.
  Future<({OpenedAccount opened, String recoveryKey})> recover({
    required String email,
    required String recoveryKey,
    required String newPassword,
  }) async {
    _checkPassword(newPassword);
    final account = _find(email);
    if (account == null) {
      throw const AuthException('No account on this device uses that email.');
    }
    final key = await _attempt(
      account,
      () => KeyVault.unwrap(
        account.recoveryKey,
        KeyVault.normaliseRecoveryKey(recoveryKey),
      ),
      'That recovery key does not match.',
    );
    final fresh = KeyVault.newRecoveryKey();
    account
      ..passwordKey = await _wrapPassword(key, newPassword)
      ..recoveryKey = await _wrapRecovery(key, fresh);
    await _accounts.save(account);
    return (opened: (account: account, key: key), recoveryKey: fresh);
  }

  Future<void> changePassword(
    Account account,
    String current,
    String next,
  ) async {
    _checkPassword(next);
    final key = await _attempt(
      account,
      () => KeyVault.unwrap(account.passwordKey, current),
      'Your current password is wrong.',
    );
    account.passwordKey = await _wrapPassword(key, next);
    await _accounts.save(account);
  }

  /// Throws unless [password] is right. Used before deleting an account.
  Future<void> verify(Account account, String password) => _attempt(
    account,
    () => KeyVault.unwrap(account.passwordKey, password),
    'Wrong password.',
  );

  Future<void> delete(Account account) => _accounts.delete(account);

  void _checkPassword(String password) {
    if (password.length < minPasswordLength) {
      throw const AuthException(
        'Use at least $minPasswordLength characters for the password.',
      );
    }
  }

  Future<WrappedKey> _wrapPassword(List<int> key, String password) =>
      KeyVault.wrap(key, password, KeyVault.passwordIterations);

  Future<WrappedKey> _wrapRecovery(List<int> key, String recovery) =>
      KeyVault.wrap(
        key,
        KeyVault.normaliseRecoveryKey(recovery),
        KeyVault.recoveryIterations,
      );

  /// Runs one unlock attempt and applies the lock-out rules.
  Future<List<int>> _attempt(
    Account account,
    Future<List<int>?> Function() unlock,
    String failure,
  ) async {
    final until = account.lockedUntil;
    if (until != null && Clock.now().isBefore(until)) {
      final seconds = (until.difference(Clock.now()).inMilliseconds / 1000)
          .ceil();
      throw AuthException(
        'Too many wrong attempts. Try again in '
        '${seconds > 90 ? '${(seconds / 60).ceil()} minutes' : '$seconds seconds'}.',
      );
    }
    final key = await unlock();
    if (key == null) {
      account.failedAttempts++;
      final extra = account.failedAttempts - attemptsBeforeLock;
      if (extra >= 0) {
        // 30 s, 1 min, 2 min ... up to 16 min.
        final wait = Duration(seconds: 30 * pow(2, min(extra, 5)).toInt());
        account.lockedUntil = Clock.now().add(wait);
      }
      await _accounts.save(account);
      throw AuthException(failure);
    }
    if (account.failedAttempts > 0 || account.lockedUntil != null) {
      account
        ..failedAttempts = 0
        ..lockedUntil = null;
      await _accounts.save(account);
    }
    return key;
  }
}
