import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/local_account_card.dart';
import '../widgets/page_layout.dart';
import '../widgets/preferences_card.dart';

/// Settings: your name, your daily learning target, and your account. Nothing else.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PageBody(maxWidth: 720, children: const [
      PageHeader(title: 'Settings'),
      PreferencesCard(),
      SizedBox(height: 16),
      LocalAccountCard(),
    ]);
  }
}
