import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../widgets/common/empty_state.dart';
import '../../widgets/dashboard/progress_indicator_card.dart';
import '../../widgets/dashboard/stat_card.dart';
import '../../widgets/dashboard/upcoming_task_tile.dart';
import '../tasks/add_edit_task_screen.dart';
import '../tasks/task_detail_screen.dart';

class DashboardScreen extends StatelessWidget {
  final void Function(int tabIndex, String? filter)? onNavigateTab;

  const DashboardScreen({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final studentName = auth.user?.displayName.split(' ').first ?? 'Student';
    final currentDateStr = DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now());

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            if (auth.user != null) {
              taskProvider.initUser(auth.user!.uid);
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header: Greeting & Current Date
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentDateStr.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Hello, $studentName 👋',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Quick Action Create Task Icon
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AddEditTaskScreen(),
                          ),
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 24),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Academic Progress Card
                ProgressIndicatorCard(
                  completionRate: taskProvider.completionRate,
                  completedTasks: taskProvider.completedTasksCount,
                  totalTasks: taskProvider.totalTasksCount,
                ),
                const SizedBox(height: 20),

                // Statistics Grid Rows
                Row(
                  children: [
                    StatCard(
                      title: 'Total Tasks',
                      count: taskProvider.totalTasksCount,
                      icon: Icons.assignment_outlined,
                      color: AppColors.primary,
                      onTap: () {
                        onNavigateTab?.call(1, 'All Tasks');
                      },
                    ),
                    const SizedBox(width: 12),
                    StatCard(
                      title: 'Pending',
                      count: taskProvider.pendingTasksCount,
                      icon: Icons.hourglass_empty_rounded,
                      color: AppColors.statusPending,
                      onTap: () {
                        onNavigateTab?.call(1, 'Pending');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    StatCard(
                      title: 'Ongoing',
                      count: taskProvider.ongoingTasksCount,
                      icon: Icons.autorenew_rounded,
                      color: AppColors.statusOngoing,
                      onTap: () {
                        onNavigateTab?.call(1, 'Ongoing');
                      },
                    ),
                    const SizedBox(width: 12),
                    StatCard(
                      title: 'Completed',
                      count: taskProvider.completedTasksCount,
                      icon: Icons.check_circle_outline_rounded,
                      color: AppColors.statusCompleted,
                      onTap: () {
                        onNavigateTab?.call(1, 'Completed');
                      },
                    ),
                    const SizedBox(width: 12),
                    StatCard(
                      title: 'Overdue',
                      count: taskProvider.overdueTasksCount,
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.statusOverdue,
                      onTap: () {
                        onNavigateTab?.call(1, 'Overdue');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Upcoming Deadlines Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Upcoming Deadlines',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    if (taskProvider.upcomingDeadlines.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          onNavigateTab?.call(1, 'All Tasks');
                        },
                        child: const Text('View All'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                if (taskProvider.upcomingDeadlines.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.celebration_rounded,
                          size: 36,
                          color: AppColors.primary.withValues(alpha: 0.7),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No upcoming deadlines!',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'You are completely caught up with your study schedule.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...taskProvider.upcomingDeadlines.map((task) {
                    return UpcomingTaskTile(
                      task: task,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TaskDetailScreen(taskId: task.id),
                          ),
                        );
                      },
                    );
                  }),

                const SizedBox(height: 28),

                // Recently Added Tasks Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Recently Added',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                if (taskProvider.recentlyAddedTasks.isEmpty)
                  EmptyState(
                    icon: Icons.post_add_rounded,
                    title: 'No Tasks Added Yet',
                    description:
                        'Tap the + button above to create your first assignment, project, or exam reminder.',
                  )
                else
                  ...taskProvider.recentlyAddedTasks.map((task) {
                    return UpcomingTaskTile(
                      task: task,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => TaskDetailScreen(taskId: task.id),
                          ),
                        );
                      },
                    );
                  }),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
