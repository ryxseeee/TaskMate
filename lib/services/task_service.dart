import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/services/local_storage.dart';
import '../firebase_options.dart';
import '../models/task_model.dart';
import 'notification_service.dart';
import 'storage_service.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  final StorageService _storageService = StorageService();

  static final Map<String, StreamController<List<TaskModel>>> _localControllers =
      {};

  CollectionReference _tasksRef(String userId) {
    return _firestore.collection('users').doc(userId).collection('tasks');
  }

  StreamController<List<TaskModel>> _controllerFor(String userId) {
    final existing = _localControllers[userId];
    if (existing == null || existing.isClosed) {
      final controller = StreamController<List<TaskModel>>.broadcast();
      _localControllers[userId] = controller;
      return controller;
    }
    return existing;
  }

  Future<List<TaskModel>> _saveLocalList(
    String userId,
    List<TaskModel> tasks,
  ) async {
    tasks.sort((a, b) => a.deadlineDateTime.compareTo(b.deadlineDateTime));
    await LocalStorageService.cacheTasks(userId, tasks);
    final controller = _controllerFor(userId);
    if (!controller.isClosed) {
      controller.add(List.unmodifiable(tasks));
    }
    return tasks;
  }

  /// Real-time stream of student tasks ordered by due date.
  Stream<List<TaskModel>> getTasksStream(String userId) {
    if (userId.isEmpty) return Stream.value(const []);

    if (DefaultFirebaseOptions.isConfigured) {
      return _tasksRef(userId)
          .orderBy('dueDate', descending: false)
          .snapshots(includeMetadataChanges: true)
          .map((snapshot) {
            final tasks = snapshot.docs
                .map(
                  (doc) => TaskModel.fromMap(
                    (doc.data() as Map<String, dynamic>?) ??
                        const <String, dynamic>{},
                    doc.id,
                  ),
                )
                .toList();
            LocalStorageService.cacheTasks(userId, tasks);
            return tasks;
          })
          .handleError((error) {
            debugPrint('Firestore tasks stream error: $error');
            return <TaskModel>[];
          });
    }

    final controller = _controllerFor(userId);
    LocalStorageService.getCachedTasks(userId).then((tasks) {
      if (!controller.isClosed) {
        controller.add(List.unmodifiable(tasks));
      }
    });
    return controller.stream;
  }

  /// Fetch tasks once (tries server and cache, then falls back to local storage).
  Future<List<TaskModel>> getTasksOnce(String userId) async {
    if (userId.isEmpty) return const [];

    if (DefaultFirebaseOptions.isConfigured) {
      try {
        final snapshot = await _tasksRef(userId)
            .orderBy('dueDate', descending: false)
            .get(const GetOptions(source: Source.serverAndCache));

        final tasks = snapshot.docs
            .map(
              (doc) => TaskModel.fromMap(
                (doc.data() as Map<String, dynamic>?) ??
                    const <String, dynamic>{},
                doc.id,
              ),
            )
            .toList();

        await LocalStorageService.cacheTasks(userId, tasks);
        return tasks;
      } catch (e) {
        debugPrint('Falling back to local cached tasks due to: $e');
      }
    }

    return LocalStorageService.getCachedTasks(userId);
  }

  /// Create a new task.
  Future<TaskModel> createTask(TaskModel task) async {
    try {
      final now = DateTime.now();
      final taskId = task.id.isEmpty ? const Uuid().v4() : task.id;
      final notificationId =
          task.notificationId ?? (now.millisecondsSinceEpoch % 1000000);

      final taskToSave = task.copyWith(
        id: taskId,
        notificationId: notificationId,
        createdAt: now,
        updatedAt: now,
      );

      if (DefaultFirebaseOptions.isConfigured) {
        await _tasksRef(task.userId).doc(taskId).set(taskToSave.toMap());
      } else {
        final tasks = await LocalStorageService.getCachedTasks(task.userId);
        tasks.removeWhere((t) => t.id == taskId);
        tasks.add(taskToSave);
        await _saveLocalList(task.userId, tasks);
      }

      if (taskToSave.reminderMinutesBefore != null) {
        await _scheduleTaskReminder(taskToSave);
      }
      await _notifyIfPastDue(taskToSave);

      return taskToSave;
    } catch (e) {
      debugPrint('Error creating task: $e');
      throw Exception('Failed to save task: $e');
    }
  }

  /// Update an existing task.
  Future<void> updateTask(TaskModel task) async {
    try {
      final updatedTask = task.copyWith(updatedAt: DateTime.now());

      if (DefaultFirebaseOptions.isConfigured) {
        await _tasksRef(task.userId).doc(task.id).update(updatedTask.toMap());
      } else {
        final tasks = await LocalStorageService.getCachedTasks(task.userId);
        final index = tasks.indexWhere((t) => t.id == task.id);
        if (index != -1) {
          tasks[index] = updatedTask;
        } else {
          tasks.add(updatedTask);
        }
        await _saveLocalList(task.userId, tasks);
      }

      await _syncTaskReminder(updatedTask);
    } catch (e) {
      debugPrint('Error updating task: $e');
      throw Exception('Failed to update task: $e');
    }
  }

  /// Quick update task status (Pending, Ongoing, Completed).
  Future<void> updateStatus(TaskModel task, String newStatus) async {
    try {
      final now = DateTime.now();
      final updated = task.copyWith(status: newStatus, updatedAt: now);

      if (DefaultFirebaseOptions.isConfigured) {
        await _tasksRef(task.userId).doc(task.id).update({
          'status': newStatus,
          'updatedAt': now.toIso8601String(),
        });
      } else {
        final tasks = await LocalStorageService.getCachedTasks(task.userId);
        final index = tasks.indexWhere((t) => t.id == task.id);
        if (index != -1) {
          tasks[index] = updated;
          await _saveLocalList(task.userId, tasks);
        }
      }

      await _syncTaskReminder(updated);
    } catch (e) {
      debugPrint('Error updating status: $e');
      throw Exception('Failed to change status: $e');
    }
  }

  /// Delete a task, its attachments, and its scheduled notification.
  Future<void> deleteTask(TaskModel task) async {
    try {
      if (task.notificationId != null) {
        await _notificationService.cancelReminder(task.notificationId!);
        await _notificationService.cancelReminder(task.notificationId! + 1000000);
      }

      for (final attachment in task.attachments) {
        await _storageService.deleteAttachment(attachment.storagePath);
      }

      if (DefaultFirebaseOptions.isConfigured) {
        await _tasksRef(task.userId).doc(task.id).delete();
      } else {
        final tasks = await LocalStorageService.getCachedTasks(task.userId);
        tasks.removeWhere((t) => t.id == task.id);
        await _saveLocalList(task.userId, tasks);
      }
    } catch (e) {
      debugPrint('Error deleting task: $e');
      throw Exception('Failed to delete task: $e');
    }
  }

  Future<void> _syncTaskReminder(TaskModel task) async {
    final isCompleted = task.status.toLowerCase() == 'completed';
    if (isCompleted) {
      if (task.notificationId != null) {
        await _notificationService.cancelReminder(task.notificationId!);
        await _notificationService.cancelReminder(task.notificationId! + 1000000);
      }
      return;
    }

    if (task.reminderMinutesBefore != null) {
      await _scheduleTaskReminder(task);
    }

    await _notifyIfPastDue(task);
  }

  Future<void> _scheduleTaskReminder(TaskModel task) async {
    if (task.notificationId == null || task.reminderMinutesBefore == null) return;

    final scheduledDate = task.deadlineDateTime.subtract(
      Duration(minutes: task.reminderMinutesBefore!),
    );

    if (scheduledDate.isAfter(DateTime.now())) {
      await _notificationService.scheduleTaskReminder(
        id: task.notificationId!,
        title: 'Task Due: ${task.title}',
        body:
            '${task.subject.isNotEmpty ? "[${task.subject}] " : ""}Deadline in ${task.reminderMinutesBefore} minutes!',
        scheduledDate: scheduledDate,
        payload: task.id,
      );
    }
  }

  Future<void> _notifyIfPastDue(TaskModel task) async {
    final isCompleted = task.status.toLowerCase() == 'completed';
    if (isCompleted) return;

    if (DateTime.now().isAfter(task.deadlineDateTime)) {
      final overdueId =
          (task.notificationId ?? (task.id.hashCode.abs() % 900000)) + 1000000;

      await _notificationService.scheduleTaskReminder(
        id: overdueId,
        title: 'Task Overdue: ${task.title}',
        body:
            '${task.subject.isNotEmpty ? "[${task.subject}] " : ""}This task is past its due date!',
        scheduledDate: DateTime.now().add(const Duration(seconds: 2)),
        payload: task.id,
      );
    }
  }
}