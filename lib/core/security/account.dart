import '../models/entity.dart';
import 'key_vault.dart';

/// What is stored in the clear so that an account can be opened.
class Account implements Entity {
  Account({
    required this.id,
    required this.email,
    required this.name,
    required this.passwordKey,
    required this.recoveryKey,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  factory Account.fromJson(Json j) => Account(
    id: j['id'],
    email: j['email'],
    name: j['name'],
    passwordKey: WrappedKey.fromJson(j['passwordKey']),
    recoveryKey: WrappedKey.fromJson(j['recoveryKey']),
    failedAttempts: j['failedAttempts'] ?? 0,
    lockedUntil: dateOrNull(j['lockedUntil']),
  );

  @override
  final String id;
  final String email;
  String name;
  WrappedKey passwordKey;
  WrappedKey recoveryKey;
  int failedAttempts;
  DateTime? lockedUntil;

  @override
  Json toJson() => {
    'id': id,
    'email': email,
    'name': name,
    'passwordKey': passwordKey.toJson(),
    'recoveryKey': recoveryKey.toJson(),
    'failedAttempts': failedAttempts,
    'lockedUntil': lockedUntil?.toIso8601String(),
  };
}
