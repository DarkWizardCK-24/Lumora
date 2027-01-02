import 'core/data/hive_storage.dart';
import 'core/providers/session_provider.dart';
import 'ui/app.dart';
import 'ui/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final session = await SessionProvider.open(await HiveStorage.open());
    runApp(LumoraApp(session: session));
  } catch (error) {
    debugPrint('Opening the storage failed: $error');
    runApp(const _StorageError());
  }
}

/// Shown when the data folder is locked, mostly by a second open window.
class _StorageError extends StatelessWidget {
  const _StorageError();

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(AccentTheme.indigo),
    home: const Scaffold(
      body: Center(
        child: EmptyState(
          icon: Icons.lock_clock_rounded,
          title: 'Lumora could not open its data',
          message:
              'It may already be open in another window. Close that one '
              'and start Lumora again.',
        ),
      ),
    ),
  );
}
