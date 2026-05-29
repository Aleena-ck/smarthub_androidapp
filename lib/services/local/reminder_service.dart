// lib/services/local/reminder_service.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../providers/workspace_provider.dart';
import '../../models/workspace_items/reminder.dart';
import '../../models/workspace_items/workspace_item.dart';
import 'notification_service.dart';
import '../../utils/helpers.dart';
import '../../utils/validators.dart';

class ReminderService {
  final BuildContext context;

  ReminderService({required this.context});

  /// Show create reminder dialog
  void showCreateReminderDialog() {
    final TextEditingController reminderController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Set Reminder'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: reminderController,
                  decoration: const InputDecoration(
                    hintText: 'Reminder title',
                    border: OutlineInputBorder(),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: Text('Date: ${_formatDate(selectedDate)}'),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: Text('Time: ${selectedTime.format(context)}'),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() => selectedTime = picked);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => _saveReminder(
                  title: reminderController.text,
                  date: selectedDate,
                  time: selectedTime,
                ),
                child: const Text('Set Reminder'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Save reminder to workspace and schedule notification
  Future<void> _saveReminder({
    required String title,
    required DateTime date,
    required TimeOfDay time,
  }) async {
    if (!Validators.isNotEmpty(title)) {
      Helpers.showError(context, 'Reminder title is required');
      return;
    }

    final appState = Provider.of<AppState>(context, listen: false);
    final workspaceProvider = Provider.of<WorkspaceProvider>(context, listen: false);
    final workspaceId = workspaceProvider.currentWorkspace?.id ?? 'general';
    
    final reminderDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    
    if (reminderDateTime.isBefore(DateTime.now())) {
      Helpers.showError(context, 'Reminder time cannot be in the past');
      return;
    }
    
    // Add to workspace items
    // ✅ CORRECT - Use concrete Reminder class
final newReminder = Reminder(
  id: DateTime.now().millisecondsSinceEpoch.toString(),
  workspaceId: workspaceId,
  title: title,
  subtitle: 'Reminder for ${_formatDate(date)} at ${time.format(context)}',
  icon: Icons.notifications_active_rounded,
  reminderTime: reminderDateTime,
  isRecurring: false,
  isCompleted: false,
  createdAt: DateTime.now(),
  updatedAt: DateTime.now(),
);

print('=== REMINDER DEBUG ===');
print('Reminder title: $title');
print('Current workspace ID: $workspaceId');
print('Reminder workspaceId: ${newReminder.workspaceId}');

    appState.addWorkspaceItem(newReminder, workspaceId: workspaceId);
    appState.addActivity('🔔 Reminder set: $title');

    print('Items in current workspace: ${appState.workspaceItems.length}');
for (var item in appState.workspaceItems) {
  print('  - ${item.title} (${item.runtimeType})');
}
    
    // Schedule notification
    await NotificationService().scheduleCustomReminder(
      title: '🔔 Reminder',
      body: title,
      scheduledTime: reminderDateTime,
      reminderId: DateTime.now().millisecondsSinceEpoch.toString(),
    );
    
    if (context.mounted) {
      Navigator.pop(context);
      Helpers.showSuccess(context, 'Reminder set for ${_formatDate(date)} at ${time.format(context)}');
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  /// Get all reminders from workspace items
  List<WorkspaceItem> getReminders() {
    final appState = Provider.of<AppState>(context, listen: false);
    return appState.workspaceItems.where((item) =>
      item.icon == Icons.notifications_active_rounded ||
      item.subtitle.toLowerCase().contains('reminder')
    ).toList();
  }

  /// Delete a reminder
  Future<void> deleteReminder(int index) async {
    final appState = Provider.of<AppState>(context, listen: false);
    final reminder = appState.workspaceItems[index];
    
    appState.removeWorkspaceItem(index);
    appState.addActivity('Reminder deleted: ${reminder.title}');
    
    if (context.mounted) {
      Helpers.showSuccess(context, 'Reminder deleted: ${reminder.title}');
    }
  }
}