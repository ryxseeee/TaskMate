import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class CategoryBadge extends StatelessWidget {
  final String category;

  const CategoryBadge({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;

    switch (category.toLowerCase()) {
      case 'assignment':
        color = AppColors.categoryAssignment;
        icon = Icons.assignment_outlined;
        break;
      case 'project':
        color = AppColors.categoryProject;
        icon = Icons.folder_open_rounded;
        break;
      case 'quiz':
        color = AppColors.categoryQuiz;
        icon = Icons.quiz_outlined;
        break;
      case 'examination':
        color = AppColors.categoryExam;
        icon = Icons.school_outlined;
        break;
      case 'other':
      default:
        color = AppColors.categoryOther;
        icon = Icons.bookmark_border_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            category,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
