import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/validators.dart';
import '../../models/attachment_model.dart';
import '../../models/task_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/task_provider.dart';
import '../../services/storage_service.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

class AddEditTaskScreen extends StatefulWidget {
  final TaskModel? existingTask;

  const AddEditTaskScreen({super.key, this.existingTask});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _subjectController;

  late String _selectedCategory;
  late String _selectedPriority;
  late String _selectedStatus;
  late DateTime _selectedDueDate;
  late TimeOfDay _selectedDueTime;
  int? _reminderMinutes;

  List<TaskAttachment> _attachments = [];
  final List<PlatformFile> _newFilesToUpload = [];
  bool _isSaving = false;
  String _savingStatusText = '';

  final StorageService _storageService = StorageService();

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;

    _titleController = TextEditingController(text: task?.title ?? '');
    _descController = TextEditingController(text: task?.description ?? '');
    _subjectController = TextEditingController(text: task?.subject ?? '');

    _selectedCategory = task?.category ?? AppConstants.categories.first;
    _selectedPriority = task?.priority ?? 'Medium';
    _selectedStatus = task?.status ?? 'Pending';
    _selectedDueDate = task?.dueDate ?? DateTime.now().add(const Duration(days: 1));
    _selectedDueTime = task != null
        ? TaskDateUtils.stringToTimeOfDay(task.dueTime)
        : const TimeOfDay(hour: 23, minute: 59);

    _reminderMinutes = task?.reminderMinutesBefore ?? 60; // 1 hour before default
    _attachments = task != null ? List.from(task.attachments) : [];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDueDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDueDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedDueTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDueTime = picked;
      });
    }
  }

  Future<void> _pickAttachments() async {
    try {
      final files = await _storageService.pickFiles(allowMultiple: true);
      if (files.isNotEmpty) {
        setState(() {
          _newFilesToUpload.addAll(files);
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.statusOverdue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _removeExistingAttachment(int index) {
    setState(() {
      _attachments.removeAt(index);
    });
  }

  void _removeNewFile(int index) {
    setState(() {
      _newFilesToUpload.removeAt(index);
    });
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final taskProvider = context.read<TaskProvider>();
    final userId = auth.user?.uid;

    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: You must be signed in to save tasks.'),
          backgroundColor: AppColors.statusOverdue,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _savingStatusText = 'Saving task...';
    });

    try {
      final taskId = widget.existingTask?.id.isNotEmpty == true
          ? widget.existingTask!.id
          : DateTime.now().millisecondsSinceEpoch.toString();

      // Upload newly added files if any
      List<TaskAttachment> finalAttachments = List.from(_attachments);
      if (_newFilesToUpload.isNotEmpty) {
        setState(() {
          _savingStatusText = 'Uploading attachments...';
        });

        for (final file in _newFilesToUpload) {
          final uploaded = await _storageService.uploadTaskAttachment(
            userId: userId,
            taskId: taskId,
            file: file,
          );
          finalAttachments.add(uploaded);
        }
      }

      final taskToSave = TaskModel(
        id: taskId,
        userId: userId,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        subject: _subjectController.text.trim(),
        category: _selectedCategory,
        dueDate: _selectedDueDate,
        dueTime: TaskDateUtils.timeOfDayToString(_selectedDueTime),
        priority: _selectedPriority,
        status: _selectedStatus,
        attachments: finalAttachments,
        reminderMinutesBefore: _reminderMinutes,
        notificationId: widget.existingTask?.notificationId,
        createdAt: widget.existingTask?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (widget.existingTask != null) {
        await taskProvider.updateTask(taskToSave);
      } else {
        await taskProvider.addTask(taskToSave);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.existingTask != null
                ? 'Task updated successfully!'
                : 'Task created successfully!',
          ),
          backgroundColor: AppColors.statusCompleted,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: ${e.toString()}'),
          backgroundColor: AppColors.statusOverdue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEditing = widget.existingTask != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Task' : 'New Academic Task'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title Field
                CustomTextField(
                  label: 'Task Title *',
                  hint: 'e.g. Research Paper Draft, Calculus Problem Set',
                  controller: _titleController,
                  validator: (val) => Validators.validateRequired(val, 'Task title'),
                ),
                const SizedBox(height: 18),

                // Subject Field
                CustomTextField(
                  label: 'Subject / Course',
                  hint: 'e.g. CS101, Linear Algebra, Organic Chemistry',
                  controller: _subjectController,
                  prefixIcon: Icons.menu_book_rounded,
                ),
                const SizedBox(height: 18),

                // Description Field
                CustomTextField(
                  label: 'Description & Notes',
                  hint: 'Add instructions, submission guidelines, rubric details...',
                  controller: _descController,
                  maxLines: 4,
                ),
                const SizedBox(height: 20),

                // Category Selection
                Text(
                  'Category',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppConstants.categories.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedCategory = cat);
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Priority Selection
                Text(
                  'Priority Level',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: AppConstants.priorities.map((priority) {
                    final isSelected = _selectedPriority == priority;
                    Color priorityColor;
                    if (priority == 'High') {
                      priorityColor = AppColors.priorityHigh;
                    } else if (priority == 'Medium') {
                      priorityColor = AppColors.priorityMedium;
                    } else {
                      priorityColor = AppColors.priorityLow;
                    }

                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() => _selectedPriority = priority);
                          },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: isSelected
                                ? priorityColor.withValues(alpha: 0.15)
                                : Colors.transparent,
                            side: BorderSide(
                              color: isSelected ? priorityColor : (isDark ? AppColors.borderDark : AppColors.borderLight),
                              width: isSelected ? 2 : 1,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            priority,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? priorityColor
                                  : (isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Status Selection
                Text(
                  'Current Status',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: AppConstants.statuses.map((status) {
                    final isSelected = _selectedStatus == status;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Center(child: Text(status)),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) setState(() => _selectedStatus = status);
                          },
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Due Date & Time Pickers
                Row(
                  children: [
                    // Date
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Due Date *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: _pickDate,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.surfaceDark : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_month_rounded, size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      DateFormat('MMM d, yyyy').format(_selectedDueDate),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Time
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Due Time *',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: _pickTime,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                              decoration: BoxDecoration(
                                color: isDark ? AppColors.surfaceDark : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.access_time_rounded, size: 18, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _selectedDueTime.format(context),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Reminder Notification Dropdown
                Text(
                  'Deadline Reminder Notification',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: _reminderMinutes,
                      isExpanded: true,
                      icon: const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('No reminder'),
                        ),
                        ...AppConstants.reminderOptions.entries.map((entry) {
                          return DropdownMenuItem<int?>(
                            value: entry.value,
                            child: Text(entry.key),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _reminderMinutes = val;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Attachments Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Attachments',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _pickAttachments,
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                      label: const Text('Add File / Image'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // List of existing attachments
                if (_attachments.isNotEmpty) ...[
                  ..._attachments.asMap().entries.map((entry) {
                    final index = entry.key;
                    final att = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.cardDark : AppColors.cardLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            att.isImage ? Icons.image_outlined : Icons.insert_drive_file_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  att.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  att.formattedSize,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.statusOverdue),
                            onPressed: () => _removeExistingAttachment(index),
                          ),
                        ],
                      ),
                    );
                  }),
                ],

                // List of new files to upload
                if (_newFilesToUpload.isNotEmpty) ...[
                  ..._newFilesToUpload.asMap().entries.map((entry) {
                    final index = entry.key;
                    final file = entry.value;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withValues(alpha: isDark ? 0.1 : 0.4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.cloud_upload_outlined, size: 20, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  file.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Ready to upload (${(file.size / 1024).toStringAsFixed(1)} KB)',
                                  style: const TextStyle(fontSize: 11, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.statusOverdue),
                            onPressed: () => _removeNewFile(index),
                          ),
                        ],
                      ),
                    );
                  }),
                ],

                if (_attachments.isEmpty && _newFilesToUpload.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surfaceDark : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'No attachments added yet (Max 15MB: PDF, images, docs)',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                        ),
                      ),
                    ),
                  ),

                const SizedBox(height: 36),

                // Save Button
                CustomButton(
                  text: _isSaving ? _savingStatusText : (isEditing ? 'Save Changes' : 'Create Task'),
                  isLoading: _isSaving,
                  onPressed: _handleSave,
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
