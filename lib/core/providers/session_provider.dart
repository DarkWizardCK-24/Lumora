import 'package:flutter/foundation.dart';

import '../data/record_store.dart';
import '../security/account.dart';
import '../security/auth_service.dart';
import 'learning_store.dart';

/// Who is signed in, and their open data.
class SessionProvider extends ChangeNotifier {
  SessionProvider._(this._engine, this.auth);

  static Future<SessionProvider> open(StorageEngine engine) async =>
      SessionProvider._(engine, AuthService(await engine.openAccounts()));

  final StorageEngine _engine;
  final AuthService auth;

  Account? account;
  LearningStore? store;

  /// A new recovery key the learner still has to write down.
  String? pendingRecoveryKey;

  Future<void> signIn(String email, String password) async =>
      _enter(await auth.signIn(email, password));

  Future<void> create(String name, String email, String password) async {
    final result = await auth.create(
      name: name,
      email: email,
      password: password,
    );
    await _enter(result.opened, recoveryKey: result.recoveryKey);
  }

  Future<void> recover(String email, String key, String newPassword) async {
    final result = await auth.recover(
      email: email,
      recoveryKey: key,
      newPassword: newPassword,
    );
    await _enter(result.opened, recoveryKey: result.recoveryKey);
  }

  void recoveryKeySaved() {
    pendingRecoveryKey = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    final closing = store;
    account = null;
    store = null;
    notifyListeners();
    // Open editors save their last words while they are being removed.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await closing?.close();
  }

  Future<void> deleteAccount(String password) async {
    final leaving = account!;
    await auth.verify(leaving, password);
    await signOut();
    await _engine.deleteVault(leaving.id);
    await auth.delete(leaving);
    notifyListeners();
  }

  Future<void> _enter(OpenedAccount opened, {String? recoveryKey}) async {
    store = LearningStore(
      await _engine.openVault(opened.account.id, opened.key),
    );
    account = opened.account;
    pendingRecoveryKey = recoveryKey;
    notifyListeners();
  }
}
