import '../flows/task_flow.dart';
import '../ui.dart';

/// One to-do row. Swipe to delete, tap to edit.
class TaskTile extends StatelessWidget {
  const TaskTile({super.key, required this.task, this.showDue = true});

  final Task task;
  final bool showDue;

  void _delete(BuildContext context) {
    final store = context.read<LearningStore>();
    store.tasks.delete(task);
    context.showMessage(
      'Task deleted.',
      action: 'Undo',
      onAction: () => store.tasks.save(task),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<LearningStore>();
    final c = context.colors;
    final target = store.targets[task.targetId];
    final late = !task.isDone && (task.due?.isBefore(Clock.today()) ?? false);
    final tone = switch (task.priority) {
      TaskPriority.high => c.danger,
      TaskPriority.medium => c.warning,
      TaskPriority.low => c.info,
    };
    final tags = [
      if (task.due != null && (showDue || late))
        Pill(
          Fmt.relativeDay(task.due!),
          icon: Icons.event_rounded,
          color: late ? c.danger : null,
        ),
      if (task.checklist.isNotEmpty)
        Pill(
          '${task.checklist.doneCount}/${task.checklist.length}',
          icon: Icons.checklist_rounded,
        ),
      if (target != null)
        Pill(target.title, color: labelColor(target.colorIndex)),
    ];
    return Dismissible(
      key: ValueKey('swipe-${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: c.danger.withValues(alpha: 0.12),
        child: Icon(Icons.delete_outline_rounded, color: c.danger),
      ),
      onDismissed: (_) => _delete(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showTaskForm(context, task: task),
        child: Row(
          children: [
            TickCircle(
              done: task.isDone,
              label: task.title,
              color: c.success,
              size: 20,
              onTap: () => store.toggleTask(task),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DoneText(task.title, done: task.isDone),
                    if (tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Wrap(spacing: 6, runSpacing: 4, children: tags),
                      ),
                  ],
                ),
              ),
            ),
            if (!task.isDone)
              Tooltip(
                message: '${task.priority.label} priority',
                child: Icon(Icons.flag_rounded, size: 16, color: tone),
              ),
            IconButton(
              tooltip: 'Delete task',
              onPressed: () => _delete(context),
              icon: Icon(Icons.close_rounded, size: 16, color: c.inkSoft),
            ),
          ],
        ),
      ),
    );
  }
}

/// Type a task, press Enter, type the next one.
class QuickTaskField extends StatefulWidget {
  const QuickTaskField({super.key, this.due, this.framed = false});

  final DateTime? due;
  final bool framed;

  @override
  State<QuickTaskField> createState() => _QuickTaskFieldState();
}

class _QuickTaskFieldState extends State<QuickTaskField> {
  final _input = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    context.read<LearningStore>().tasks.save(
      Task(title: title, due: widget.due),
    );
    _input.clear();
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _input,
    focusNode: _focus,
    onSubmitted: (_) => _add(),
    textCapitalization: TextCapitalization.sentences,
    textAlignVertical: TextAlignVertical.center,
    decoration: InputDecoration(
      isCollapsed: !widget.framed,
      hintText: 'Add a task and press Enter',
      prefixIcon: const Icon(Icons.add_task_rounded, size: 20),
      suffixIcon: IconButton(
        tooltip: 'Add task',
        onPressed: _add,
        icon: const Icon(Icons.keyboard_return_rounded, size: 18),
      ),
      filled: widget.framed ? null : false,
      border: widget.framed ? null : InputBorder.none,
      enabledBorder: widget.framed ? null : InputBorder.none,
      focusedBorder: widget.framed ? null : InputBorder.none,
    ),
  );
}
