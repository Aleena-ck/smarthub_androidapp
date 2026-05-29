// lib/services/local/task_service.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../providers/workspace_provider.dart';
import '../../models/workspace_items/task.dart';
import '../../models/workspace_items/workspace_item.dart';
import '../api/task_api.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';
import 'notification_service.dart';

class TaskService {
  final BuildContext context;

  TaskService({required this.context});

  /// Get all tasks from current workspace
  List<Task> getTasks() {
    final appState = Provider.of<AppState>(context, listen: false);
    final workspaceProvider = Provider.of<WorkspaceProvider>(context, listen: false);
    final workspaceId = workspaceProvider.currentWorkspace?.id;
    
    if (workspaceId == null) return [];
    
    return appState.workspaceItems
        .whereType<Task>()
        .where((task) => task.workspaceId == workspaceId)
        .toList();
  }

  /// Get pending tasks count
  int getPendingTasksCount() {
    final tasks = getTasks();
    return tasks.where((task) => task.status != TaskStatus.completed).length;
  }

  /// Get overdue tasks count
  int getOverdueTasksCount() {
    final tasks = getTasks();
    return tasks.where((task) => task.isOverdue).length;
  }

  /// Create a new task
  Future<bool> createTask({
    required String title,
    String description = '',
    String priority = 'medium',
    DateTime? dueDate,
  }) async {
    if (!Validators.isNotEmpty(title)) {
      Helpers.showError(context, 'Task title is required');
      return false;
    }
    
    final appState = Provider.of<AppState>(context, listen: false);
    final workspaceProvider = Provider.of<WorkspaceProvider>(context, listen: false);
    final workspaceId = workspaceProvider.currentWorkspace?.id;
    
    if (workspaceId == null) {
      Helpers.showError(context, 'No workspace selected');
      return false;
    }
    
    try {
      final response = await TaskApi.createTask(
        title: title,
        description: description,
        priority: priority,
        dueDate: dueDate?.toIso8601String(),
        workspaceId: workspaceId,
      );
      
      if (response['success'] == true) {
        final backendData = response['data'];
        
        // Create task object from backend response
        final newTask = Task(
          id: backendData?['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
          workspaceId: workspaceId,
          title: backendData?['title'] ?? title,
          subtitle: 'Priority: ${backendData?['priority'] ?? priority}',
          icon: _getPriorityIcon(priority),
          description: backendData?['description'] ?? description,
          priority: _parsePriority(backendData?['priority'] ?? priority),
          status: _parseStatus(backendData?['status'] ?? 'pending'),
          dueDate: backendData?['due_date'] != null 
              ? DateTime.parse(backendData['due_date']) 
              : dueDate,
          reminderAt: backendData?['reminder_at'] != null 
              ? DateTime.parse(backendData['reminder_at']) 
              : null,
          createdAt: backendData?['created_at'] != null 
              ? DateTime.parse(backendData['created_at']) 
              : DateTime.now(),
          updatedAt: backendData?['updated_at'] != null 
              ? DateTime.parse(backendData['updated_at']) 
              : DateTime.now(),
        );
        
        appState.addWorkspaceItem(newTask, workspaceId: workspaceId);
        
        if (dueDate != null) {
          await NotificationService().scheduleDeadlineNotification(
            taskName: title,
            deadline: dueDate,
            taskId: newTask.id,
          );
        }
        
        appState.addActivity('✅ Task created: $title');
        Helpers.showSuccess(context, 'Task created!');
        return true;
      } else {
        Helpers.showError(context, response['error'] ?? 'Failed to create task');
        return false;
      }
    } catch (e) {
      print('Create task error: $e');
      Helpers.showError(context, 'Failed to create task: ${e.toString()}');
      return false;
    }
  }

  /// Complete a task
  Future<bool> completeTask(String taskId) async {
    final appState = Provider.of<AppState>(context, listen: false);
    
    try {
      final response = await TaskApi.completeTask(taskId);
      if (response['success'] == true) {
        // Find and remove the task
        final index = appState.workspaceItems.indexWhere((item) => item.id == taskId);
        if (index != -1) {
          final task = appState.workspaceItems[index];
          appState.removeWorkspaceItem(index);
          appState.addActivity('✅ Task completed: ${task.title}');
        }
        Helpers.showSuccess(context, 'Task completed!');
        return true;
      } else {
        Helpers.showError(context, response['error'] ?? 'Failed to complete task');
        return false;
      }
    } catch (e) {
      Helpers.showError(context, 'Failed to complete task: ${e.toString()}');
      return false;
    }
  }

  /// Delete a task
  Future<bool> deleteTask(String taskId) async {
    try {
      final response = await TaskApi.deleteTask(taskId);
      if (response['success'] == true) {
        Helpers.showSuccess(context, 'Task deleted');
        return true;
      }
      Helpers.showError(context, response['error'] ?? 'Failed to delete task');
      return false;
    } catch (e) {
      Helpers.showError(context, 'Failed to delete task: ${e.toString()}');
      return false;
    }
  }

  /// Update task status
  Future<bool> updateTaskStatus(String taskId, String status) async {
    try {
      final response = await TaskApi.updateTask(
        taskId: taskId,
        status: status,
      );
      
      if (response['success'] == true) {
        Helpers.showSuccess(context, 'Task updated');
        return true;
      }
      Helpers.showError(context, response['error'] ?? 'Failed to update task');
      return false;
    } catch (e) {
      Helpers.showError(context, 'Failed to update task: ${e.toString()}');
      return false;
    }
  }

  /// Show create task dialog
  void showCreateTaskDialog() {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  String selectedPriority = 'medium';
  DateTime? selectedDueDate;

  showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          title: const Text('Create Task'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    hintText: 'Task title',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    hintText: 'Description (optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                // Priority Selection - Make it visible and clear
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedPriority,
                      isExpanded: true,
                      hint: const Text('Select Priority'),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('🔵 Low')),
                        DropdownMenuItem(value: 'medium', child: Text('🟡 Medium')),
                        DropdownMenuItem(value: 'high', child: Text('🔴 High')),
                      ],
                      onChanged: (value) => setDialogState(() => selectedPriority = value!),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: Text(selectedDueDate != null 
                      ? 'Due: ${_formatDate(selectedDueDate!)}' 
                      : 'Set due date (optional)'),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDueDate = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) {
                  Helpers.showError(context, 'Please enter a task title');
                  return;
                }
                Navigator.pop(dialogContext);
                await createTask(
                  title: titleController.text.trim(),
                  description: descriptionController.text,
                  priority: selectedPriority,
                  dueDate: selectedDueDate,
                );
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    ),
  );
}

  /// Navigate to tasks (workspace screen)
  void viewTasks() {
    Navigator.pushNamed(context, '/workspace');
  }

  // ============ HELPER METHODS ============

  IconData _getPriorityIcon(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Icons.flag;
      case 'medium':
        return Icons.flag_outlined;
      case 'low':
        return Icons.flag_outlined;
      default:
        return Icons.task_alt;
    }
  }

  TaskPriority _parsePriority(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return TaskPriority.high;
      case 'medium':
        return TaskPriority.medium;
      case 'low':
        return TaskPriority.low;
      default:
        return TaskPriority.medium;
    }
  }

  TaskStatus _parseStatus(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return TaskStatus.pending;
      case 'in_progress':
        return TaskStatus.inProgress;
      case 'completed':
        return TaskStatus.completed;
      case 'archived':
        return TaskStatus.archived;
      default:
        return TaskStatus.pending;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}