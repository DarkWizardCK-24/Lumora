import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:lumora/core/data/hive_storage.dart';
import 'package:lumora/core/providers/session_provider.dart';
import 'package:lumora/core/security/auth_service.dart';
import 'package:lumora/core/security/key_vault.dart';
import 'package:lumora/ui/ui.dart';

import '../support/demo_data.dart';
import '../support/memory_storage.dart';

Matcher fails(String text) => throwsA(
  isA<AuthException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  setUp(() => Clock.source = () => demoNow);

  test('sign in, lock-out and recovery', () async {
    final session = await SessionProvider.open(MemoryStorage());
    await expectLater(session.create('A', 'bad', 'password1'), fails('email'));
    await expectLater(session.create('A', 'a@b.co', 'short'), fails('least 8'));
    await session.create('Asha', 'A@b.co ', 'password1');
    final recoveryKey = session.pendingRecoveryKey!;
    await session.store!.tasks.save(Task(title: 'keep me'));
    await session.signOut();
    expect(session.store, isNull);

    for (var i = 0; i < AuthService.attemptsBeforeLock; i++) {
      await expectLater(session.signIn('a@b.co', 'nope$i'), fails('Wrong'));
    }
    // Even the right password has to wait now.
    await expectLater(
      session.signIn('a@b.co', 'password1'),
      fails('30 seconds'),
    );
    Clock.source = () => demoNow.add(const Duration(seconds: 31));
    await session.recover('a@b.co', recoveryKey.toLowerCase(), 'password2');
    expect(session.store!.tasks.all.single.title, 'keep me');
    expect(session.pendingRecoveryKey, isNot(recoveryKey));
    await session.signOut();
    await expectLater(session.signIn('a@b.co', 'password1'), fails('Wrong'));
    await session.signIn('a@b.co', 'password2');

    await expectLater(session.deleteAccount('wrong'), fails('Wrong'));
    await session.deleteAccount('password2');
    expect(session.auth.hasAccounts, isFalse);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('data on disk is encrypted and needs the right key', () async {
    final folder = await Directory.systemTemp.createTemp('lumora_test');
    Hive.init(folder.path);
    final storage = HiveStorage.forTesting();
    final key = KeyVault.randomBytes(32);
    var vault = await storage.openVault('a', key);
    await vault.putAll({'note/1': 'my secret sentence'});
    await vault.putBytes('f', Uint8List.fromList('file secret'.codeUnits));
    await vault.close();

    for (final file in folder.listSync().whereType<File>()) {
      final text = String.fromCharCodes(file.readAsBytesSync());
      expect(text, isNot(contains('secret')), reason: file.path);
    }

    vault = await storage.openVault('a', key);
    expect(vault.readAll(), {'note/1': 'my secret sentence'});
    expect(String.fromCharCodes((await vault.readBytes('f'))!), 'file secret');
    await vault.close();
    await storage.deleteVault('a');
    await Hive.close();
    await folder.delete(recursive: true);
  });
}
