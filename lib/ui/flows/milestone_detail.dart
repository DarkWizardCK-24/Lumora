import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/colors/app_colors.dart';
import '../../core/models/attachment.dart';
import '../../core/models/milestone.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/repository.dart';
import '../../core/services/snapshot.dart';
import '../../core/utils/date_format.dart';
import '../../core/utils/format.dart';
import '../../core/utils/responsive.dart';
import '../widgets/attachments_view.dart';
import '../widgets/checklist_view.dart';
import 'milestone_flow.dart';

/// One place for a milestone: tick it off, break it into steps, attach what you wrote.
Future<void> showMilestoneDetail(BuildContext context, Milestone m) {
  final body = _MilestoneDetail(m.id);
  if (Responsive.isCompact(context)) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        builder: (c, scroll) => body.withController(scroll),
      ),
    );
  }
  return showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720), child: body),
    ),
  );
}

class _MilestoneDetail extends ConsumerWidget {
  const _MilestoneDetail(this.id, {this.controller});
  final String id;
  final ScrollController? controller;

  _MilestoneDetail withController(ScrollController c) => _MilestoneDetail(id, controller: c);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Snapshot? s = ref.watch(snapshotProvider).value;
    final m = s?.milestones.where((x) => x.id == id).firstOrNull;
    if (s == null || m == null) return const SizedBox(height: 160, child: Center(child: CircularProgressIndicator()));
    final repo = ref.read(repoProvider);
    final goal = s.goals.where((g) => g.id == m.goalId).firstOrNull;
    final overdue = !m.done && m.dueDate != null && m.dueDate!.isBefore(s.today);
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(children: [
          Expanded(child: Text(m.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800))),
          IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => editMilestone(context, ref, s, milestone: m)),
          IconButton(tooltip: 'Close', icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        ]),
        Text([
          if (goal != null) goal.title,
          if (m.dueDate != null) 'Due ${fmtDate(m.dueDate!)}',
          if (m.estimatedMinutes > 0) fmtMinutes(m.estimatedMinutes),
        ].join(' · '), style: const TextStyle(color: Palette.muted)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          FilterChip(
            avatar: Icon(m.done ? Icons.check_circle : Icons.circle_outlined, size: 18, color: m.done ? Palette.success : Palette.muted),
            label: Text(m.done ? 'Completed ${fmtDate(fromMs(m.completedAt!))}' : (overdue ? 'Overdue — mark complete' : 'Mark complete')),
            selected: m.done,
            onSelected: (v) {
              m.completedAt = v ? nowMs() : null;
              repo.saveMilestone(m);
            },
          ),
        ]),
        if (m.criteria.isNotEmpty) ...[
          const SizedBox(height: 14),
          _heading(context, 'Done when'),
          Text(m.criteria),
        ],
        if (m.description.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(m.description, style: const TextStyle(color: Palette.muted)),
        ],
        const SizedBox(height: 20),
        _heading(context, 'Checklist'),
        ChecklistView(parentType: Parent.milestone, parentId: m.id, hint: 'Add a step, e.g. Finish loops exercises'),
        const SizedBox(height: 20),
        _heading(context, 'Programs, files and notes'),
        AttachmentsView(parentType: Parent.milestone, parentId: m.id),
      ],
    );
  }

  Widget _heading(BuildContext context, String t) =>
      Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)));
}
