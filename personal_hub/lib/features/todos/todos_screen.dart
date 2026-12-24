import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/core/theme/app_colors.dart';
import 'package:personal_hub/core/utils/date_helpers.dart';
import 'package:personal_hub/core/widgets/add_button.dart';
import 'package:personal_hub/core/widgets/error_view.dart';
import 'package:personal_hub/core/widgets/loading_view.dart';

import 'todo_data.dart';

enum _View {
  open('Open'),
  today('Today'),
  important('Starred'),
  done('Done'),
  all('All');

  const _View(this.label);
  final String label;
  bool accepts(Todo task) => switch (this) {
    open => !task.done,
    today => !task.done && task.due == DateHelpers.dateOnly(DateTime.now()),
    important => task.important && !task.done,
    done => task.done,
    all => true,
  };
}

class TodosScreen extends ConsumerStatefulWidget {
  const TodosScreen({super.key});
  @override
  ConsumerState<TodosScreen> createState() => _TodosScreenState();
}

class _TodosScreenState extends ConsumerState<TodosScreen> {
  _View view = _View.open;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _write(Future<void> operation) async {
    try {
      await operation;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save your change. Please try again.'),
        ),
      );
    }
  }

  Future<void> _edit([Todo? task]) async {
    final document = ref.read(todoStoreProvider).doc(task?.id);
    final result = await showModalBottomSheet<Todo>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _Editor(task: task, id: document.id),
    );
    if (result == null || !mounted) return;
    if (task == null) {
      search.clear();
      setState(() => view = _View.open);
      await _write(document.set(result.toMap()));
    } else {
      await _write(document.update(result.toMap()..remove('done')));
    }
  }

  void _delete(Todo task) {
    final store = ref.read(todoStoreProvider);
    _write(store.doc(task.id).delete());
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Task deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await _write(store.doc(task.id).set(task.toMap()));
              if (mounted) ref.invalidate(todosProvider);
            },
          ),
        ),
      );
  }

  void _update(Todo task, String key, bool value) {
    _write(
      ref.read(todoStoreProvider).doc(task.id).update({
        key: value,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(todosProvider);
    final query = search.text.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(title: const Text('To-do')),
      floatingActionButton: AddButton(
        label: 'Add task',
        onPressed: () => _edit(),
      ),
      body: tasks.when(
        loading: () => const LoadingView(),
        error: (_, _) => ErrorView(
          message: 'Unable to load tasks.',
          onRetry: () => ref.invalidate(todosProvider),
        ),
        data: (all) {
          final visible = all
              .where(
                (t) =>
                    view.accepts(t) &&
                    '${t.title} ${t.details}'.toLowerCase().contains(query),
              )
              .toList();
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search tasks',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: search.text.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close),
                                  onPressed: () => setState(search.clear),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final option in _View.values)
                            ChoiceChip(
                              showCheckmark: false,
                              padding: EdgeInsets.zero,
                              labelPadding: const EdgeInsets.symmetric(
                                horizontal: 9,
                              ),
                              label: Text(option.label),
                              selected: view == option,
                              onSelected: (_) => setState(() => view = option),
                            ),
                        ],
                      ),
                      if (all.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            '${all.where((t) => t.done).length} of ${all.length} completed',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (visible.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        all.isEmpty
                            ? 'Add your first task.'
                            : query.isNotEmpty
                            ? 'No matching tasks.'
                            : view == _View.open
                            ? 'All caught up!'
                            : 'No tasks here.',
                      ),
                    ),
                  ),
                ),
              SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (context, index) {
                  final task = visible[index];
                  return ListTile(
                    key: ValueKey(task.id),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    leading: Checkbox(
                      value: task.done,
                      onChanged: (value) => _update(task, 'done', value!),
                    ),
                    title: Text(
                      task.title,
                      style: TextStyle(
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: task.due == null && task.details.isEmpty
                        ? null
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (task.details.isNotEmpty)
                                Text(
                                  task.details,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              if (task.due != null)
                                Text(
                                  "${task.overdue ? 'Overdue · ' : ''}${DateHelpers.formatShortDate(task.due!)} ${task.due!.year}",
                                  style: TextStyle(
                                    color: task.overdue
                                        ? AppColors.expense(context)
                                        : null,
                                  ),
                                ),
                            ],
                          ),
                    onTap: () => _edit(task),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: task.important ? 'Unstar task' : 'Star task',
                          icon: Icon(
                            task.important
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: task.important
                                ? AppColors.warning(context)
                                : null,
                          ),
                          onPressed: () =>
                              _update(task, 'pinned', !task.important),
                        ),
                        IconButton(
                          tooltip: 'Delete task',
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => _delete(task),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor({required this.task, required this.id});
  final Todo? task;
  final String id;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late String title = widget.task?.title ?? '';
  late String details = widget.task?.details ?? '';
  late bool star = widget.task?.important ?? false;
  late DateTime? due = widget.task?.due;
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.task == null ? 'New task' : 'Edit task',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: title,
            autofocus: true,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Task'),
            onChanged: (v) => setState(() => title = v),
          ),
          TextFormField(
            initialValue: details,
            maxLength: 2000,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Details (optional)'),
            onChanged: (v) => details = v,
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(
                    due == null
                        ? 'Due date'
                        : '${DateHelpers.formatShortDate(due!)} ${due!.year}',
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: due ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (mounted && picked != null) setState(() => due = picked);
                  },
                ),
              ),
              if (due != null)
                IconButton(
                  tooltip: 'Clear due date',
                  onPressed: () => setState(() => due = null),
                  icon: const Icon(Icons.close),
                ),
              IconButton(
                tooltip: star ? 'Unstar task' : 'Star task',
                onPressed: () => setState(() => star = !star),
                icon: Icon(
                  star ? Icons.star_rounded : Icons.star_outline_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: title.trim().isEmpty
                ? null
                : () => Navigator.pop(
                    context,
                    Todo(
                      id: widget.id,
                      title: title.trim(),
                      details: details.trim(),
                      due: due,
                      important: star,
                      done: widget.task?.done ?? false,
                    ),
                  ),
            child: const Text('Save task'),
          ),
        ],
      ),
    );
  }
}
