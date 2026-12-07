class AppConstants {
  static const String appName = 'TaskMate';
  static const String appTagline = 'Student Task & Deadline Manager';

  // Task Categories
  static const List<String> categories = [
    'Assignment',
    'Project',
    'Quiz',
    'Examination',
    'Other',
  ];

  // Task Priorities
  static const List<String> priorities = [
    'Low',
    'Medium',
    'High',
  ];

  // Task Statuses
  static const List<String> statuses = [
    'Pending',
    'Ongoing',
    'Completed',
  ];

  // Filter Options for Tasks Screen
  static const List<String> taskFilters = [
    'All Tasks',
    'Pending',
    'Ongoing',
    'Completed',
    'Overdue',
  ];

  // Sort Options
  static const List<String> sortOptions = [
    'Due Date',
    'Priority',
    'Recently Added',
  ];

  // Reminder Offsets (in minutes before deadline)
  static const Map<String, int> reminderOptions = {
    'At time of deadline': 0,
    '15 minutes before': 15,
    '30 minutes before': 30,
    '1 hour before': 60,
    '2 hours before': 120,
    '1 day before': 1440,
    '2 days before': 2880,
  };
}
