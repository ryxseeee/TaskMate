import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/tasks/task_card.dart';
import 'add_edit_task_screen.dart';
import 'task_detail_screen.dart';

class TasksScreen extends StatefulWidget {
  final String? initialFilter;

  const TasksScreen({super.key, this.initialFilter});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialFilter != null) {
        context.read<TaskProvider>().setFilter(widget.initialFilter!);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showSortModal(BuildContext context) {
    final taskProvider = context.read<TaskProvider>();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Sort Tasks By',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                ...AppConstants.sortOptions.map((option) {
                  final isSelected = taskProvider.sortBy == option;
                  return ListTile(
                    title: Text(option),
                    trailing: isSelected
                        ? const Icon(Icons.check, color: AppColors.primary)
                        : null,
                    onTap: () {
                      taskProvider.setSortBy(option);
                      Navigator.of(ctx).pop();
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filteredTasks = taskProvider.filteredTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort_rounded),
            tooltip: 'Sort Options',
            onPressed: () => _showSortModal(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEditTaskScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Task'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => taskProvider.setSearchQuery(val),
                decoration: InputDecoration(
                  hintText: 'Search tasks, subjects, categories...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            taskProvider.setSearchQuery('');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),

            // Horizontal Filter Chips
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: AppConstants.taskFilters.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = AppConstants.taskFilters[index];
                  final isSelected = taskProvider.selectedFilter == filter;

                  int count = 0;
                  if (filter == 'All Tasks') {
                    count = taskProvider.totalTasksCount;
                  } else if (filter == 'Pending') {
                    count = taskProvider.pendingTasksCount;
                  } else if (filter == 'Ongoing') {
                    count = taskProvider.ongoingTasksCount;
                  } else if (filter == 'Completed') {
                    count = taskProvider.completedTasksCount;
                  } else if (filter == 'Overdue') {
                    count = taskProvider.overdueTasksCount;
                  }

                  return ChoiceChip(
                    label: Text('$filter ($count)'),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) taskProvider.setFilter(filter);
                    },
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Task List
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  if (auth.user != null) {
                    taskProvider.initUser(auth.user!.uid);
                  }
                },
                child: filteredTasks.isEmpty
                    ? SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Container(
                          height: MediaQuery.of(context).size.height * 0.55,
                          alignment: Alignment.center,
                          child: EmptyState(
                            icon: taskProvider.searchQuery.isNotEmpty
                                ? Icons.search_off_rounded
                                : Icons.task_alt_rounded,
                            title: taskProvider.searchQuery.isNotEmpty
                                ? 'No Matching Tasks Found'
                                : 'No ${taskProvider.selectedFilter} Tasks',
                            description: taskProvider.searchQuery.isNotEmpty
                                ? 'Try searching with a different keyword or course code.'
                                : 'You currently have no tasks matching this filter category.',
                            actionText: 'Create Task',
                            onAction: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const AddEditTaskScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(
                          left: 16,
                          right: 16,
                          top: 8,
                          bottom: 80,
                        ),
                        itemCount: filteredTasks.length,
                        itemBuilder: (context, index) {
                          final task = filteredTasks[index];
                          return TaskCard(
                            task: task,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => TaskDetailScreen(taskId: task.id),
                                ),
                              );
                            },
                            onStatusToggle: (value) {
                              final newStatus = (value == true) ? 'Completed' : 'Ongoing';
                              taskProvider.updateTaskStatus(task, newStatus);
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
