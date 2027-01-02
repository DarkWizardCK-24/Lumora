import '../../components/task_tile.dart';
import '../../flows/task_flow.dart';
import '../../ui.dart';
import 'task_overview.dart';

/// The to-do list, grouped by when things are due.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  bool _showDone = false;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<LearningStore>();
    final groups = store.groupedTasks;
    final done = groups[TaskGroup.done]!;
    final open = store.tasks.length - done.length;
    return AppPage(
      title: 'Tasks',
      subtitle: open == 0 ? 'Nothing open' : '$open open',
      actions: [
        PrimaryAction(
          label: 'New task',
          onPressed: () => showTaskForm(context, due: Clock.today()),
        ),
      ],
      children: [
        TwoColumns(
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              QuickTaskField(due: Clock.today(), framed: true),
              const SizedBox(height: 12),
              if (store.tasks.length == 0)
                const Intro(
                  icon: Icons.task_alt_rounded,
                  title: 'A clear list',
                  message:
                      'Type above to add something for today, or use the '
                      'add button to set a date, priority and steps.',
                  steps: [
                    (
                      icon: Icons.keyboard_return_rounded,
                      title: 'Type and press Enter',
                      text: 'The task is due today, ready to tick off.',
                    ),
                    (
                      icon: Icons.tune_rounded,
                      title: 'Add the details',
                      text: 'Give it a date, a priority, steps or a target.',
                    ),
                    (
                      icon: Icons.done_all_rounded,
                      title: 'Tick it off',
                      text: 'Late tasks stay on top until they are done.',
                    ),
                  ],
                ),
              for (final group in TaskGroup.values)
                if (group != TaskGroup.done && groups[group]!.isNotEmpty)
                  _group(context, group, groups[group]!),
              if (done.isNotEmpty) ...[
                TextButton.icon(
                  onPressed: () => setState(() => _showDone = !_showDone),
                  icon: AnimatedRotation(
                    turns: _showDone ? 0.25 : 0,
                    duration: Motion.quick(context),
                    child: const Icon(Icons.chevron_right_rounded),
                  ),
                  label: Text('Done (${done.length})'),
                ),
                AnimatedSize(
                  duration: Motion.normal(context),
                  curve: Motion.curve,
                  alignment: Alignment.topCenter,
                  child: _showDone
                      ? _group(context, TaskGroup.done, done)
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ],
          ),
          side: const TaskOverview(),
        ),
      ],
    );
  }

  Widget _group(BuildContext context, TaskGroup group, List<Task> tasks) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: SectionTitle(group.label, count: '${tasks.length}'),
              ),
              for (final task in tasks)
                TaskTile(
                  key: ValueKey(task.id),
                  task: task,
                  showDue: group != TaskGroup.today,
                ),
            ],
          ),
        ),
      );
}
