import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/utils/date_utils.dart';
import 'attachment_model.dart';

class TaskModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String subject;
  final String category; // Assignment, Project, Quiz, Examination, Other
  final DateTime dueDate;
  final String dueTime; // "HH:mm" in 24h format
  final String priority; // Low, Medium, High
  final String status; // Pending, Ongoing, Completed
  final List<TaskAttachment> attachments;
  final int? reminderMinutesBefore;
  final int? notificationId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.subject,
    required this.category,
    required this.dueDate,
    required this.dueTime,
    required this.priority,
    required this.status,
    this.attachments = const [],
    this.reminderMinutesBefore,
    this.notificationId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// True if deadline is in the past and task is NOT marked as completed
  bool get isOverdue {
    return TaskDateUtils.isTaskOverdue(dueDate, dueTime, status);
  }

  /// Calculates the effective status ('Completed', 'Overdue', 'Ongoing', 'Pending')
  String get effectiveStatus {
    if (status.toLowerCase() == 'completed') {
      return 'Completed';
    }
    if (isOverdue) {
      return 'Overdue';
    }
    return status;
  }

  /// The exact combined DateTime of the deadline
  DateTime get deadlineDateTime {
    return TaskDateUtils.combineDateAndTime(dueDate, dueTime);
  }

  /// Copy with pattern
  TaskModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? subject,
    String? category,
    DateTime? dueDate,
    String? dueTime,
    String? priority,
    String? status,
    List<TaskAttachment>? attachments,
    int? reminderMinutesBefore,
    int? notificationId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      subject: subject ?? this.subject,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      attachments: attachments ?? this.attachments,
      reminderMinutesBefore: reminderMinutesBefore ?? this.reminderMinutesBefore,
      notificationId: notificationId ?? this.notificationId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'description': description,
      'subject': subject,
      'category': category,
      'dueDate': dueDate.toIso8601String(),
      'dueTime': dueTime,
      'priority': priority,
      'status': status,
      'attachments': attachments.map((a) => a.toMap()).toList(),
      'reminderMinutesBefore': reminderMinutesBefore,
      'notificationId': notificationId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    DateTime parseTimestamp(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    final rawAttachments = map['attachments'];
    List<TaskAttachment> parsedAttachments = [];
    if (rawAttachments is List) {
      parsedAttachments = rawAttachments
          .map((a) => TaskAttachment.fromMap(Map<String, dynamic>.from(a as Map)))
          .toList();
    }

    return TaskModel(
      id: docId ?? (map['id'] as String? ?? ''),
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      category: map['category'] as String? ?? 'Assignment',
      dueDate: parseTimestamp(map['dueDate']),
      dueTime: map['dueTime'] as String? ?? '23:59',
      priority: map['priority'] as String? ?? 'Medium',
      status: map['status'] as String? ?? 'Pending',
      attachments: parsedAttachments,
      reminderMinutesBefore: (map['reminderMinutesBefore'] as num?)?.toInt(),
      notificationId: (map['notificationId'] as num?)?.toInt(),
      createdAt: parseTimestamp(map['createdAt']),
      updatedAt: parseTimestamp(map['updatedAt']),
    );
  }
}
