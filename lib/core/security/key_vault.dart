import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

/// A data key encrypted ("wrapped") with a key derived from a secret.
class WrappedKey {
  const WrappedKey({
    required this.salt,
    required this.iterations,
    required this.box,
  });

  factory WrappedKey.fromJson(Map<String, dynamic> j) => WrappedKey(
    salt: base64Decode(j['salt']),
    iterations: j['iterations'],
    box: base64Decode(j['box']),
  );

  final List<int> salt;
  final int iterations;
  final List<int> box;

  Map<String, dynamic> toJson() => {
    'salt': base64Encode(salt),
    'iterations': iterations,
    'box': base64Encode(box),
  };
}

/// Creates, wraps and unwraps the random key that encrypts an account.
///
/// The key is wrapped twice, by the password and by the recovery key, so a
/// forgotten password can be replaced without re-encrypting any data.
abstract final class KeyVault {
  static const passwordIterations = 210000;

  /// The recovery key is random and long, so it needs little stretching.
  static const recoveryIterations = 10000;

  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static final _random = Random.secure();

  static List<int> randomBytes(int length) =>
      List.generate(length, (_) => _random.nextInt(256));

  /// 24 characters in groups of four: about 120 bits.
  static String newRecoveryKey() => List.generate(
    6,
    (_) => List.generate(
      4,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join(),
  ).join('-');

  static String normaliseRecoveryKey(String input) =>
      input.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static Future<WrappedKey> wrap(
    List<int> dataKey,
    String secret,
    int iterations,
  ) async {
    final salt = randomBytes(16);
    final box = await AesGcm.with256bits().encrypt(
      dataKey,
      secretKey: SecretKey(await _derive(secret, salt, iterations)),
    );
    return WrappedKey(
      salt: salt,
      iterations: iterations,
      box: box.concatenation(),
    );
  }

  /// The data key, or null when [secret] is wrong.
  static Future<List<int>?> unwrap(WrappedKey wrapped, String secret) async {
    final key = await _derive(secret, wrapped.salt, wrapped.iterations);
    try {
      return await AesGcm.with256bits().decrypt(
        SecretBox.fromConcatenation(
          wrapped.box,
          nonceLength: 12,
          macLength: 16,
        ),
        secretKey: SecretKey(key),
      );
    } on SecretBoxAuthenticationError {
      return null;
    }
  }

  static Future<List<int>> _derive(String secret, List<int> salt, int rounds) =>
      compute(_pbkdf2, (secret, salt, rounds));
}

Future<List<int>> _pbkdf2((String, List<int>, int) input) async {
  final (secret, salt, rounds) = input;
  final key = await Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: rounds,
    bits: 256,
  ).deriveKeyFromPassword(password: secret, nonce: salt);
  return key.extractBytes();
}
