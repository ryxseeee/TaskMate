import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class TaskDateUtils {
  /// Combines a DateTime (date part) and time string ("HH:mm") into a single DateTime.
  static DateTime combineDateAndTime(DateTime date, String timeStr) {
    int hour = 23;
    int minute = 59;

    try {
      if (timeStr.isNotEmpty) {
        final parts = timeStr.split(':');
        if (parts.length >= 2) {
          hour = int.tryParse(parts[0].trim()) ?? 23;
          minute = int.tryParse(parts[1].trim()) ?? 59;
        }
      }
    } catch (_) {}

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  /// Determines whether a task is overdue dynamically.
  /// Rule: Overdue if and only if status != 'Completed' AND combined deadline < now.
  static bool isTaskOverdue(DateTime dueDate, String dueTime, String status) {
    if (status.toLowerCase() == 'completed') {
      return false;
    }
    final deadline = combineDateAndTime(dueDate, dueTime);
    return deadline.isBefore(DateTime.now());
  }

  /// Formats date for display: e.g. "Nov 6, 2026"
  static String formatDate(DateTime date) {
    return DateFormat('MMM d, yyyy').format(date);
  }

  /// Formats time string: converts "14:30" to "2:30 PM"
  static String formatTimeString(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length >= 2) {
        final hour = int.parse(parts[0].trim());
        final minute = int.parse(parts[1].trim());
        final dt = DateTime(2026, 1, 1, hour, minute);
        return DateFormat('h:mm a').format(dt);
      }
    } catch (_) {}
    return timeStr;
  }

  /// Converts TimeOfDay to 24-hour string "HH:mm"
  static String timeOfDayToString(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Converts 24-hour string "HH:mm" to TimeOfDay
  static TimeOfDay stringToTimeOfDay(String timeStr) {
    try {
      final parts = timeStr.split(':');
      if (parts.length >= 2) {
        return TimeOfDay(
          hour: int.parse(parts[0].trim()),
          minute: int.parse(parts[1].trim()),
        );
      }
    } catch (_) {}
    return const TimeOfDay(hour: 12, minute: 0);
  }

  /// Human-friendly relative deadline badge string
  static String getRelativeTimeSpan(DateTime dueDate, String dueTime, String status) {
    if (status.toLowerCase() == 'completed') {
      return 'Completed';
    }

    final deadline = combineDateAndTime(dueDate, dueTime);
    final now = DateTime.now();
    final difference = deadline.difference(now);

    if (difference.isNegative) {
      final overdueDiff = now.difference(deadline);
      if (overdueDiff.inDays > 0) {
        return 'Overdue by ${overdueDiff.inDays}d';
      } else if (overdueDiff.inHours > 0) {
        return 'Overdue by ${overdueDiff.inHours}h';
      } else {
        return 'Overdue by ${overdueDiff.inMinutes}m';
      }
    } else {
      if (difference.inDays == 0) {
        if (difference.inHours > 0) {
          return 'Due in ${difference.inHours}h';
        } else {
          return 'Due in ${difference.inMinutes}m';
        }
      } else if (difference.inDays == 1) {
        return 'Due tomorrow';
      } else {
        return 'Due in ${difference.inDays} days';
      }
    }
  }

  /// Check if two dates fall on the same calendar day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
