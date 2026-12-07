import 'dart:async';
import 'package:flutter/material.dart';
import '../core/utils/date_utils.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class TaskProvider extends ChangeNotifier {
  final TaskService _taskService = TaskService();
  StreamSubscription<List<TaskModel>>? _tasksSub;

  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  String? _errorMessage;

  String _selectedFilter = 'All Tasks';
  String _searchQuery = '';
  String _sortBy = 'Due Date';
  String _currentUserId = '';

  List<TaskModel> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedFilter => _selectedFilter;
  String get searchQuery => _searchQuery;
  String get sortBy => _sortBy;

  /// Initializes the real-time task stream for the logged-in user.
  void initUser(String userId) {
    if (userId.isEmpty) {
      clearUser();
      return;
    }

    if (_currentUserId == userId && _tasksSub != null) return;

    _currentUserId = userId;
    _tasksSub?.cancel();
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();

    _tasksSub = _taskService.getTasksStream(userId).listen(
      (tasksList) {
        _tasks = tasksList;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        _errorMessage = e.toString();
        notifyListeners();
      },
    );
  }

  /// Forces a fresh stream subscription for the current user.
  void refreshTasks() {
    if (_currentUserId.isEmpty) return;
    final userId = _currentUserId;
    _tasksSub?.cancel();
    _tasksSub = null;
    initUser(userId);
  }

  void clearUser() {
    _currentUserId = '';
    _tasksSub?.cancel();
    _tasksSub = null;
    _tasks = [];
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  // Setters for filters, search, and sorting
  void setFilter(String filter) {
    _selectedFilter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setSortBy(String sort) {
    _sortBy = sort;
    notifyListeners();
  }

  // --- KPI / Metric Calculations ---
  int get totalTasksCount => _tasks.length;

  int get pendingTasksCount =>
      _tasks.where((t) => t.effectiveStatus == 'Pending').length;

  int get ongoingTasksCount =>
      _tasks.where((t) => t.effectiveStatus == 'Ongoing').length;

  int get completedTasksCount =>
      _tasks.where((t) => t.effectiveStatus == 'Completed').length;

  int get overdueTasksCount =>
      _tasks.where((t) => t.effectiveStatus == 'Overdue').length;

  double get completionRate =>
      totalTasksCount > 0 ? (completedTasksCount / totalTasksCount) : 0.0;

  /// Incomplete tasks sorted by nearest deadline (first 5).
  List<TaskModel> get upcomingDeadlines {
    final incomplete =
        _tasks.where((t) => t.status.toLowerCase() != 'completed').toList();
    incomplete.sort((a, b) => a.deadlineDateTime.compareTo(b.deadlineDateTime));
    return incomplete.take(5).toList();
  }

  /// Recently created tasks (last 5).
  List<TaskModel> get recentlyAddedTasks {
    final list = List<TaskModel>.from(_tasks);
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list.take(5).toList();
  }

  /// Returns tasks due on a specific calendar day.
  List<TaskModel> getTasksForDate(DateTime date) {
    return _tasks.where((t) => TaskDateUtils.isSameDay(t.dueDate, date)).toList();
  }

  /// Filtered, searched, and sorted list for My Tasks Screen.
  List<TaskModel> get filteredTasks {
    var result = List<TaskModel>.from(_tasks);

    // 1. Search Query Filter (Title, Subject, or Category)
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase().trim();
      result = result.where((t) {
        return t.title.toLowerCase().contains(q) ||
            t.subject.toLowerCase().contains(q) ||
            t.category.toLowerCase().contains(q);
      }).toList();
    }

    // 2. Status / Category Filter
    if (_selectedFilter != 'All Tasks') {
      result = result.where((t) {
        return t.effectiveStatus.toLowerCase() == _selectedFilter.toLowerCase();
      }).toList();
    }

    // 3. Sorting
    switch (_sortBy) {
      case 'Due Date':
        result.sort((a, b) => a.deadlineDateTime.compareTo(b.deadlineDateTime));
        break;
      case 'Priority':
        int priorityScore(String p) {
          switch (p.toLowerCase()) {
            case 'high':
              return 3;
            case 'medium':
              return 2;
            case 'low':
              return 1;
            default:
              return 0;
          }
        }
        result.sort(
          (a, b) => priorityScore(b.priority).compareTo(priorityScore(a.priority)),
        );
        break;
      case 'Recently Added':
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      default:
        result.sort((a, b) => a.deadlineDateTime.compareTo(b.deadlineDateTime));
    }

    return result;
  }

  // --- CRUD Operations ---
  Future<void> addTask(TaskModel task) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();
    try {
      await _taskService.createTask(task);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTask(TaskModel task) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();
    try {
      await _taskService.updateTask(task);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateTaskStatus(TaskModel task, String newStatus) async {
    _errorMessage = null;
    try {
      await _taskService.updateStatus(task, newStatus);
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteTask(TaskModel task) async {
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();
    try {
      await _taskService.deleteTask(task);
    } catch (e) {
      _errorMessage = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _tasksSub?.cancel();
    super.dispose();
  }
}