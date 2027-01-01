import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/focus_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/services/ambient_player.dart';

/// Ambient sound choices, plus a volume slider while one is playing.
class AmbientSoundPicker extends ConsumerWidget {
  const AmbientSoundPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final player = ref.read(ambientPlayerProvider);
    return Column(children: [
      const Text('AMBIENT SOUND', style: TextStyle(color: Colors.white54, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        for (final s in AmbientSound.values)
          ChoiceChip(
            avatar: Icon(s.icon, size: 18),
            label: Text(s.label),
            selected: settings.ambientSound == s.id,
            onSelected: (_) {
              n.update(settings.copyWith(ambientSound: s.id));
              // Preview immediately so the user hears what they are picking.
              player.play(s, settings.ambientVolume);
            },
          ),
      ]),
      if (settings.ambientSound != 'off')
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(children: [
            const Icon(Icons.volume_down_rounded, color: Colors.white54),
            Expanded(
              child: Slider(
                value: settings.ambientVolume,
                onChanged: (v) {
                  player.setVolume(v);
                  n.update(settings.copyWith(ambientVolume: double.parse(v.toStringAsFixed(2))));
                },
              ),
            ),
            const Icon(Icons.volume_up_rounded, color: Colors.white54),
          ]),
        ),
    ]);
  }
}
