import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/note.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/notes_service.dart';
import '../../core/utils/date_format.dart';
import 'section_card.dart';

/// A free-text note for the day. Saved automatically as a normal note tagged with the date,
/// so it also shows up in the Notes tab.
class DayNote extends ConsumerStatefulWidget {
  const DayNote({super.key, required this.day});
  final DateTime day;
  @override
  ConsumerState<DayNote> createState() => _DayNoteState();
}

class _DayNoteState extends ConsumerState<DayNote> {
  final controller = TextEditingController();
  Note? note;
  Timer? _debounce;
  bool loaded = false, saved = false;

  String get tag => 'day-${DateFormat('yyyy-MM-dd').format(widget.day)}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final found = await ref.read(repoProvider).notes(query: tag);
    if (!mounted) return;
    setState(() {
      note = found.where((n) => n.tagList.contains(tag)).firstOrNull;
      controller.text = note?.body ?? '';
      loaded = true;
    });
  }

  void _changed(String text) {
    saved = false;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () => _save(text));
  }

  Future<void> _save(String text) async {
    final repo = ref.read(repoProvider);
    if (text.trim().isEmpty) {
      if (note != null) await repo.deleteNote(note!.id);
      note = null;
    } else {
      final n = note ?? Note(title: 'Notes · ${DateFormat('d MMM yyyy').format(widget.day)}', tags: tag);
      n.body = text;
      n.updatedAt = nowMs();
      await repo.saveNote(n);
      note = n;
    }
    if (mounted) setState(() => saved = true);
  }

  @override
  void dispose() {
    final pending = _debounce?.isActive ?? false;
    _debounce?.cancel();
    if (pending) {
      // Flush an edit that is still waiting so closing the page never loses text.
      final repo = ref.read(repoProvider);
      final text = controller.text;
      if (text.trim().isNotEmpty) {
        final n = note ?? Note(title: 'Notes · ${DateFormat('d MMM yyyy').format(widget.day)}', tags: tag);
        n.body = text;
        repo.saveNote(n);
      }
    }
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Notes for this day',
      trailing: saved ? const Text('Saved', style: TextStyle(color: Palette.success, fontSize: 12)) : null,
      child: TextField(
        controller: controller,
        enabled: loaded,
        minLines: 4,
        maxLines: 10,
        onChanged: _changed,
        decoration: const InputDecoration(hintText: 'What did you learn? Anything to remember?'),
      ),
    );
  }
}
