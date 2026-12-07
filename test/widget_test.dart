import 'package:flutter_test/flutter_test.dart';
import 'package:task_master/core/utils/date_utils.dart';
import 'package:task_master/core/utils/validators.dart';
import 'package:task_master/models/task_model.dart';

void main() {
  group('TaskMate Unit Tests', () {
    test('Overdue logic: Completed task is never overdue', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 2));
      final completedTask = TaskModel(
        id: '1',
        userId: 'u1',
        title: 'Submit Biology Report',
        description: '',
        subject: 'Bio 101',
        category: 'Assignment',
        dueDate: pastDate,
        dueTime: '10:00',
        priority: 'High',
        status: 'Completed',
        createdAt: pastDate,
        updatedAt: pastDate,
      );

      expect(completedTask.isOverdue, isFalse);
      expect(completedTask.effectiveStatus, equals('Completed'));
    });

    test('Overdue logic: Past deadline with Pending status is overdue', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 1));
      final overdueTask = TaskModel(
        id: '2',
        userId: 'u1',
        title: 'Physics Lab Report',
        description: '',
        subject: 'Physics',
        category: 'Assignment',
        dueDate: pastDate,
        dueTime: '08:00',
        priority: 'High',
        status: 'Pending',
        createdAt: pastDate,
        updatedAt: pastDate,
      );

      expect(overdueTask.isOverdue, isTrue);
      expect(overdueTask.effectiveStatus, equals('Overdue'));
    });

    test('Overdue logic: Future deadline is not overdue', () {
      final futureDate = DateTime.now().add(const Duration(days: 3));
      final futureTask = TaskModel(
        id: '3',
        userId: 'u1',
        title: 'Calculus Quiz',
        description: '',
        subject: 'Math 201',
        category: 'Quiz',
        dueDate: futureDate,
        dueTime: '23:59',
        priority: 'Medium',
        status: 'Pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      expect(futureTask.isOverdue, isFalse);
      expect(futureTask.effectiveStatus, equals('Pending'));
    });

    test('Validators test: email validation', () {
      expect(Validators.validateEmail('valid.student@university.edu'), isNull);
      expect(Validators.validateEmail('invalid-email'), isNotNull);
      expect(Validators.validateEmail(''), isNotNull);
    });

    test('Validators test: password validation', () {
      expect(Validators.validatePassword('123456'), isNull);
      expect(Validators.validatePassword('12345'), isNotNull);
      expect(Validators.validatePassword(''), isNotNull);
    });

    test('DateUtils test: combine date and time', () {
      final date = DateTime(2026, 11, 10);
      final combined = TaskDateUtils.combineDateAndTime(date, '14:30');

      expect(combined.year, equals(2026));
      expect(combined.month, equals(11));
      expect(combined.day, equals(10));
      expect(combined.hour, equals(14));
      expect(combined.minute, equals(30));
    });
  });
}
