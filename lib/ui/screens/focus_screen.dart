import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:window_manager/window_manager.dart';
import '../../core/colors/app_colors.dart';
import '../../core/colors/theme_palettes.dart';
import '../../core/models/enums.dart';
import '../../core/models/study_session.dart';
import '../../core/providers/app_providers.dart';
import '../../core/providers/focus_provider.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/services/ambient_player.dart';
import '../../core/services/pomodoro.dart';
import '../../core/services/repository.dart';
import '../../core/services/snapshot.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/pickers.dart';
import '../utils/app_snack.dart';
import '../widgets/progress_ring.dart';
import '../widgets/focus/ambient_sound_picker.dart';
import '../widgets/focus/breathing.dart';
import '../widgets/focus/minute_stepper.dart';
import '../widgets/focus/reflection_dialog.dart';

/// Full-screen, distraction-free Pomodoro timer with ambient sound and an end-of-session reflection.
class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});
  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  Timer? _tick;
  String? _subjectId, _topicId, _goalId;
  SessionType _type = SessionType.learning;
  bool _busy = false, _fullscreen = false;
  // `ref` must not be used inside dispose(), so keep what teardown needs.
  late final ProviderContainer _container;

  @override
  void initState() {
    super.initState();
    _container = ProviderScope.containerOf(context, listen: false);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    // Resume the user's saved ambient sound if a focus session is already running.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(focusProvider).running) _applySound(ref.read(settingsProvider).ambientSound);
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    if (_fullscreen) _setFullscreen(false);
    // Ambient sound keeps playing while a focus session runs in the background.
    if (!_container.read(focusProvider).running) _container.read(ambientPlayerProvider).stop();
    super.dispose();
  }

  Future<void> _setFullscreen(bool on) async {
    if (kIsWeb || !Platform.isWindows) return;
    await windowManager.setFullScreen(on);
    if (mounted) setState(() => _fullscreen = on);
  }

  void _applySound(String id) {
    final sound = AmbientSound.byId(id);
    ref.read(ambientPlayerProvider).play(sound, ref.read(settingsProvider).ambientVolume);
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/sessions');

  Future<void> _guard(Future<void> Function() f) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await f();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() => _guard(() async {
        await ref.read(focusProvider.notifier).begin(subjectId: _subjectId, topicId: _topicId, goalId: _goalId, type: _type);
        _applySound(ref.read(settingsProvider).ambientSound);
      });

  Future<void> _finish(StudySession s) => _guard(() async {
        final r = await showDialog<({int? rating, String line})>(context: context, builder: (c) => const ReflectionDialog());
        if (r == null) return; // keep focusing
        final repo = ref.read(repoProvider);
        await repo.finishSession(s, notes: r.line, rating: r.rating);
        await repo.award('first-session');
        ref.read(focusProvider.notifier).end();
        if (!mounted) return;
        toast(context, 'Session saved');
        context.go('/sessions');
      });

  @override
  Widget build(BuildContext context) {
    ref.listen<FocusState>(focusProvider, (prev, next) {
      if (prev != null && next.changes != prev.changes && mounted) {
        toast(context, next.lastChangeToBreak ? 'Focus block done. Take a break.' : 'Break over. Back to focus.');
      }
    });
    final focus = ref.watch(focusProvider);
    final active = ref.watch(activeSessionProvider).value;
    final snap = ref.watch(snapshotProvider).value;
    final primary = Theme.of(context).colorScheme.primary;
    final settings = ref.watch(settingsProvider);
    final onBreak = focus.pomodoro?.onBreak ?? false;
    final tint = onBreak ? Palette.success : primary;
    final dark = buildTheme(Brightness.dark, seed: seedFor(settings.paletteId, settings.accentColor), amoled: settings.amoled);

    return Theme(
      data: dark,
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): _PauseIntent(),
          SingleActivator(LogicalKeyboardKey.escape): _LeaveIntent(),
        },
        child: Actions(
          actions: {
            _PauseIntent: CallbackAction<_PauseIntent>(onInvoke: (_) {
              if (focus.running) ref.read(focusProvider.notifier).togglePause();
              return null;
            }),
            _LeaveIntent: CallbackAction<_LeaveIntent>(onInvoke: (_) {
              _leave();
              return null;
            }),
          },
          child: Focus(
            autofocus: true,
            child: Scaffold(
              body: AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: settings.amoled
                        ? [Colors.black, Color.lerp(Colors.black, tint, 0.18)!]
                        : [const Color(0xFF0B1220), Color.lerp(const Color(0xFF0B1220), tint, 0.32)!],
                  ),
                ),
                child: SafeArea(
                  child: Column(children: [
                    _topBar(),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 560),
                            child: focus.running && active != null
                                ? _running(context, focus.pomodoro!, active, snap, tint)
                                : _setup(context, snap, active != null),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    final running = ref.watch(focusProvider).running;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(children: [
        IconButton(
            tooltip: running ? 'Leave focus mode (session keeps running)' : 'Back',
            onPressed: _leave,
            icon: const Icon(Icons.arrow_back_rounded)),
        const Spacer(),
        if (!kIsWeb && Platform.isWindows)
          IconButton(
              tooltip: _fullscreen ? 'Exit full screen' : 'Full screen',
              onPressed: () => _setFullscreen(!_fullscreen),
              icon: Icon(_fullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded)),
      ]),
    );
  }

  // ---------------------------------------------------------------- setup ---

  Widget _setup(BuildContext context, Snapshot? snap, bool hasActive) {
    final settings = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    Widget dd<T>(String label, T? value, Map<T, String> options, ValueChanged<T?> onChanged) => DropdownButtonFormField<T?>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            DropdownMenuItem<T?>(value: null, child: const Text('None')),
            for (final e in options.entries) DropdownMenuItem<T?>(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.self_improvement_rounded, size: 56, color: Colors.white70),
      const SizedBox(height: 12),
      const Text('Focus mode', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Colors.white)),
      const SizedBox(height: 6),
      Text(
          hasActive
              ? 'A study session is already running. Enter focus mode to continue it with Pomodoro blocks.'
              : 'One distraction-free screen. Work in blocks, rest in breaks.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 24),
      if (!hasActive && snap != null) ...[
        dd<String>('Goal', _goalId, goalOptions(snap), (v) => setState(() => _goalId = v)),
        const SizedBox(height: 12),
        DropdownButtonFormField<SessionType>(
          initialValue: _type,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Session type'),
          items: [for (final e in SessionType.values) DropdownMenuItem(value: e, child: Text(e.label))],
          onChanged: (v) => setState(() => _type = v ?? _type),
        ),
        const SizedBox(height: 20),
      ],
      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
        for (final (w, b) in const [(25, 5), (50, 10), (90, 15)])
          ChoiceChip(
            label: Text('$w / $b min'),
            selected: settings.focusWorkMin == w && settings.focusBreakMin == b,
            onSelected: (_) => n.update(settings.copyWith(focusWorkMin: w, focusBreakMin: b)),
          ),
      ]),
      const SizedBox(height: 10),
      Wrap(alignment: WrapAlignment.center, spacing: 24, runSpacing: 8, children: [
        MinuteStepper(label: 'Focus', value: settings.focusWorkMin, min: 5, max: 180, step: 5, onChanged: (v) => n.update(settings.copyWith(focusWorkMin: v))),
        MinuteStepper(label: 'Break', value: settings.focusBreakMin, min: 1, max: 60, step: 1, onChanged: (v) => n.update(settings.copyWith(focusBreakMin: v))),
      ]),
      const SizedBox(height: 22),
      const AmbientSoundPicker(),
      const SizedBox(height: 26),
      FilledButton.icon(
        onPressed: _busy ? null : _start,
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text(hasActive ? 'Enter focus mode' : 'Start focusing'),
        style: FilledButton.styleFrom(minimumSize: const Size(240, 56)),
      ),
      const SizedBox(height: 10),
      const Text('Every 4th break is a long one.', style: TextStyle(color: Colors.white54, fontSize: 12)),
    ]);
  }

  // -------------------------------------------------------------- running ---

  Widget _running(BuildContext context, Pomodoro p, StudySessionHolder holder, Snapshot? snap, Color tint) {
    final now = nowMs();
    final remaining = p.remainingSeconds(now);
    final size = math.min(MediaQuery.sizeOf(context).width - 56, 320.0);
    final sess = holder.session;
    final studied = StudySession.computeActiveSeconds(sess.startedAt, now, holder.pauses);
    final label = p.onBreak ? (p.isLongBreak ? 'LONG BREAK' : 'BREAK') : (p.paused ? 'PAUSED' : 'FOCUS');
    final subject = snap == null ? null : subjectNameOf(snap, sess.subjectId);
    final goal = snap == null ? null : goalTitleOf(snap, sess.goalId);
    final context0 = [sess.type.label, ?subject, ?goal].join(' · ');
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('CYCLE ${p.cycle}', style: const TextStyle(color: Colors.white54, letterSpacing: 3, fontWeight: FontWeight.w700, fontSize: 12)),
      const SizedBox(height: 18),
      Breathing(
        enabled: p.onBreak,
        child: ProgressRing(
          value: p.progress(now),
          size: size,
          stroke: 14,
          color: tint,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(color: tint, letterSpacing: 4, fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 6),
            Text(_mmss(remaining),
                style: TextStyle(
                    fontSize: size * 0.24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            if (p.onBreak)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Stretch. Drink water.', style: TextStyle(color: Colors.white70, fontSize: 13)),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 22),
      Text(context0, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
      const SizedBox(height: 4),
      Text('${(studied / 60).floor()} min focused this session', style: const TextStyle(color: Colors.white38, fontSize: 12.5)),
      const SizedBox(height: 22),
      Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center, children: [
        if (p.onBreak)
          FilledButton.icon(
              onPressed: _busy ? null : () => ref.read(focusProvider.notifier).skipBreak(),
              icon: const Icon(Icons.skip_next_rounded),
              label: const Text('Skip break'),
              style: FilledButton.styleFrom(minimumSize: const Size(150, 52)))
        else
          FilledButton.icon(
              onPressed: _busy ? null : () => ref.read(focusProvider.notifier).togglePause(),
              icon: Icon(p.paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
              label: Text(p.paused ? 'Resume' : 'Pause'),
              style: FilledButton.styleFrom(minimumSize: const Size(150, 52))),
        OutlinedButton.icon(
            onPressed: _busy ? null : () => _finish(sess),
            icon: const Icon(Icons.flag_rounded),
            label: const Text('Finish'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(130, 52), foregroundColor: Colors.white)),
      ]),
      const SizedBox(height: 22),
      const AmbientSoundPicker(),
      const SizedBox(height: 8),
      const Text('Space pauses · Esc leaves (the session keeps running)', style: TextStyle(color: Colors.white38, fontSize: 12)),
    ]);
  }

  static String _mmss(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

class _PauseIntent extends Intent {
  const _PauseIntent();
}

class _LeaveIntent extends Intent {
  const _LeaveIntent();
}
