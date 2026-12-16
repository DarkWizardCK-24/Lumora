// Builds the demo database used for README screenshots.
// Usage: LUMORA_DEMO_OUT=<path to .db> flutter test tool/make_demo_db_test.dart
// It is not under test/, so a normal `flutter test` never runs it.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:lumora/core/services/app_database.dart';
import 'package:lumora/core/services/repository.dart';
import '../test/support/demo_data.dart';

void main() {
  final out = Platform.environment['LUMORA_DEMO_OUT'];
  test('write demo database', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final db = await AppDatabase.open(path: out);
    await seedDemoData(Repository(db));
    await db.close();
  }, skip: out == null ? 'set LUMORA_DEMO_OUT to a .db path' : false);
}
