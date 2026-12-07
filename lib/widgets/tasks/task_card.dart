import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/task_model.dart';
import 'category_badge.dart';
import 'priority_badge.dart';
import 'status_badge.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onTap;
  final ValueChanged<bool?> onStatusToggle;

  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onStatusToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted = task.status.toLowerCase() == 'completed';
    final isOverdue = task.isOverdue;

    Color leftBorderColor;
    if (isCompleted) {
      leftBorderColor = AppColors.statusCompleted;
    } else if (isOverdue) {
      leftBorderColor = AppColors.statusOverdue;
    } else {
      switch (task.priority.toLowerCase()) {
        case 'high':
          leftBorderColor = AppColors.priorityHigh;
          break;
        case 'medium':
          leftBorderColor = AppColors.priorityMedium;
          break;
        default:
          leftBorderColor = AppColors.primary;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Accent indicator line
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: leftBorderColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top badges row: Category & Priority
                        Row(
                          children: [
                            CategoryBadge(category: task.category),
                            const SizedBox(width: 6),
                            PriorityBadge(priority: task.priority),
                            const Spacer(),
                            StatusBadge(status: task.effectiveStatus),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Title & Checkbox
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      decoration: isCompleted
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: isCompleted
                                          ? (isDark
                                              ? AppColors.textMutedDark
                                              : AppColors.textMutedLight)
                                          : (isDark
                                              ? AppColors.textPrimaryDark
                                              : AppColors.textPrimaryLight),
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  if (task.subject.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      task.subject,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Transform.scale(
                              scale: 1.1,
                              child: Checkbox(
                                value: isCompleted,
                                onChanged: onStatusToggle,
                                activeColor: AppColors.statusCompleted,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 10),

                        // Bottom info: Date, Time, Attachments & Reminders
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: isOverdue
                                  ? AppColors.statusOverdue
                                  : (isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${TaskDateUtils.formatDate(task.dueDate)} • ${TaskDateUtils.formatTimeString(task.dueTime)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isOverdue
                                    ? AppColors.statusOverdue
                                    : (isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isOverdue
                                    ? AppColors.statusOverdue
                                        .withValues(alpha: 0.1)
                                    : Colors.black.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                TaskDateUtils.getRelativeTimeSpan(
                                    task.dueDate, task.dueTime, task.status),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isOverdue
                                      ? AppColors.statusOverdue
                                      : (isDark
                                          ? AppColors.textMutedDark
                                          : AppColors.textMutedLight),
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (task.attachments.isNotEmpty) ...[
                              Icon(
                                Icons.attach_file_rounded,
                                size: 14,
                                color: isDark
                                    ? AppColors.textMutedDark
                                    : AppColors.textMutedLight,
                              ),
                              Text(
                                '${task.attachments.length}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.textMutedDark
                                      : AppColors.textMutedLight,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (task.reminderMinutesBefore != null)
                              const Icon(
                                Icons.notifications_active_outlined,
                                size: 14,
                                color: AppColors.primary,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
