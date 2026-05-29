// lib/screens/workspace/workspace_content.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/app_state.dart';
import '../../../providers/workspace_provider.dart';
import '../../../models/workspace_items/task.dart';
import '../../../models/workspace_items/note.dart';
import '../../../models/workspace_items/document.dart';
import '../../../models/workspace_items/reminder.dart';
import '../../../models/workspace_items/workspace_item.dart';
import '../workspace_items/task_card.dart';
import '../workspace_items/note_card.dart';
import '../workspace_items/document_card.dart';
import '../workspace_items/reminder_card.dart';

class WorkspaceContent extends StatelessWidget {
  const WorkspaceContent({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final workspaceProvider = Provider.of<WorkspaceProvider>(context);
    final currentWorkspace = workspaceProvider.currentWorkspace;
    final filter = workspaceProvider.currentFilter.toLowerCase();
    
    print('=== WORKSPACE CONTENT DEBUG ===');
    print('Current workspace: ${currentWorkspace?.name}');
    print('Filter: $filter');
    print('Total items in AppState: ${appState.workspaceItems.length}');
    
    if (currentWorkspace == null) {
      return const Center(child: Text('Select a workspace'));
    }
    
    // FIXED: Use getItemsForWorkspace - remove duplicate lines
    final allItems = appState.getItemsForWorkspace(currentWorkspace.id);
    
    print('All items count: ${allItems.length}');
    for (var item in allItems) {
      print('Item: ${item.title} - ${item.runtimeType} - workspaceId: ${item.workspaceId}');
    }
    
    // Apply filter based on selected type
    final filteredItems = allItems.where((item) {
      if (filter == 'all') return true;
      if (filter == 'tasks') return item is Task;
      if (filter == 'notes') return item is Note;
      if (filter == 'files') return item is Document;
      if (filter == 'reminders') return item is Reminder;
      return true;
    }).toList();
    
    print('Filtered items count: ${filteredItems.length}');
    
    if (filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'DEBUG: Items in workspace: ${allItems.length}',
                style: const TextStyle(color: Colors.cyan, fontSize: 14),
              ),
            ),
            Icon(_getEmptyIcon(filter), size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _getEmptyMessage(filter),
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            if (allItems.isNotEmpty && filter != 'all')
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: TextButton(
                  onPressed: () {
                    workspaceProvider.setFilter('all');
                  },
                  child: const Text('Show all items'),
                ),
              ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredItems.length,
      itemBuilder: (context, index) {
        final item = filteredItems[index];
        
        print('Building item: ${item.title} - Type: ${item.runtimeType}');
        
        if (item is Task) {
          return TaskCard(
            task: item,
            onToggleComplete: () => _toggleTaskComplete(context, item),
            onEdit: () => _editTask(context, item),
            onDelete: () => _deleteItem(context, item, appState),
          );
        } else if (item is Note) {
          return NoteCard(
            note: item,
            onTap: () => _openNote(context, item),
            onDelete: () => _deleteItem(context, item, appState),
          );
        } else if (item is Document) {
          return DocumentCard(
            document: item,
            onDelete: () => _deleteItem(context, item, appState),
          );
        } else if (item is Reminder) {
          return ReminderCard(
            reminder: item,
            onTap: () => _openReminder(context, item),
            onDelete: () => _deleteItem(context, item, appState),
          );
        }
        
        return const SizedBox.shrink();
      },
    );
  }
  
  void _toggleTaskComplete(BuildContext context, Task task) {
    final appState = Provider.of<AppState>(context, listen: false);
    
    final updatedTask = Task(
      id: task.id,
      workspaceId: task.workspaceId,
      title: task.title,
      subtitle: task.subtitle,
      icon: task.icon,
      description: task.description,
      priority: task.priority,
      status: task.status == TaskStatus.completed ? TaskStatus.pending : TaskStatus.completed,
      dueDate: task.dueDate,
      reminderAt: task.reminderAt,
      createdAt: task.createdAt,
      updatedAt: DateTime.now(),
    );
    
    final index = appState.workspaceItems.indexWhere((item) => item.id == task.id);
    if (index != -1) {
      appState.updateWorkspaceItem(index, updatedTask);
    }
  }
  
  void _deleteItem(BuildContext context, WorkspaceItem item, AppState appState) {
    final index = appState.workspaceItems.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      final deletedItem = item;
      appState.removeWorkspaceItem(index);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${deletedItem.title} deleted'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              appState.addWorkspaceItem(deletedItem);
            },
          ),
        ),
      );
    }
  }
  
  void _editTask(BuildContext context, Task task) {
    // Edit task dialog
    final TextEditingController titleController = TextEditingController(text: task.title);
    final TextEditingController descriptionController = TextEditingController(text: task.description);
    String selectedPriority = task.priority.name;
    DateTime? selectedDueDate = task.dueDate;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Edit Task'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(hintText: 'Task title'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(hintText: 'Description'),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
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
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('🔵 Low Priority')),
                        DropdownMenuItem(value: 'medium', child: Text('🟡 Medium Priority')),
                        DropdownMenuItem(value: 'high', child: Text('🔴 High Priority')),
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
                      initialDate: selectedDueDate ?? DateTime.now(),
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
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final appState = Provider.of<AppState>(context, listen: false);
                  
                  TaskPriority priorityEnum;
                  switch (selectedPriority) {
                    case 'high':
                      priorityEnum = TaskPriority.high;
                      break;
                    case 'medium':
                      priorityEnum = TaskPriority.medium;
                      break;
                    default:
                      priorityEnum = TaskPriority.low;
                  }
                  
                  final updatedTask = Task(
                    id: task.id,
                    workspaceId: task.workspaceId,
                    title: titleController.text.trim(),
                    subtitle: descriptionController.text.isEmpty 
                        ? "Task" 
                        : descriptionController.text,
                    icon: task.icon,
                    description: descriptionController.text,
                    priority: priorityEnum,
                    status: task.status,
                    dueDate: selectedDueDate,
                    reminderAt: task.reminderAt,
                    createdAt: task.createdAt,
                    updatedAt: DateTime.now(),
                  );
                  
                  final index = appState.workspaceItems.indexWhere((i) => i.id == task.id);
                  if (index != -1) {
                    appState.updateWorkspaceItem(index, updatedTask);
                  }
                  
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Task updated!')),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }
  
  void _openNote(BuildContext context, Note note) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note.title),
        content: SingleChildScrollView(
          child: Text(note.content),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  void _openReminder(BuildContext context, Reminder reminder) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(reminder.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Time: ${_formatDateTime(reminder.reminderTime)}'),
            const SizedBox(height: 8),
            Text(reminder.isCompleted ? 'Completed' : 'Pending'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
  
  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
  
  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} at ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
  
  IconData _getEmptyIcon(String filter) {
    switch (filter) {
      case 'tasks': return Icons.task_alt;
      case 'notes': return Icons.note_add;
      case 'files': return Icons.upload_file;
      case 'reminders': return Icons.notifications_none;
      default: return Icons.inbox;
    }
  }
  
  String _getEmptyMessage(String filter) {
    switch (filter) {
      case 'tasks': return 'No tasks yet.\nTap + to add one';
      case 'notes': return 'No notes yet.\nTap + to create a note';
      case 'files': return 'No files uploaded.\nTap + to upload';
      case 'reminders': return 'No reminders set.\nTap + to set a reminder';
      default: return 'No items yet.\nTap + to add something';
    }
  }
}