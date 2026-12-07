import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/date_utils.dart';
import '../../models/task_model.dart';
import '../tasks/priority_badge.dart';

class UpcomingTaskTile extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onTap;

  const UpcomingTaskTile({
    super.key,
    required this.task,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOverdue = task.isOverdue;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isOverdue
                ? AppColors.statusOverdue.withValues(alpha: 0.12)
                : AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            isOverdue ? Icons.warning_rounded : Icons.alarm_rounded,
            color: isOverdue ? AppColors.statusOverdue : AppColors.primary,
            size: 20,
          ),
        ),
        title: Text(
          task.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        subtitle: Row(
          children: [
            if (task.subject.isNotEmpty) ...[
              Text(
                '${task.subject} • ',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ],
            Text(
              TaskDateUtils.getRelativeTimeSpan(task.dueDate, task.dueTime, task.status),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isOverdue
                    ? AppColors.statusOverdue
                    : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
              ),
            ),
          ],
        ),
        trailing: PriorityBadge(priority: task.priority),
      ),
    );
  }
}
