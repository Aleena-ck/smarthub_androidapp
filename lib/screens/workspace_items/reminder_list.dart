// lib/screens/workspace_items/reminder_list.dart
import 'package:flutter/material.dart';
import '../../../models/workspace_items/reminder.dart';
import 'reminder_card.dart';

class ReminderList extends StatelessWidget {
  final List<Reminder> reminders;
  final Function(Reminder) onReminderTap;
  final Function(Reminder) onReminderComplete;
  final Function(Reminder) onReminderDelete;

  const ReminderList({
    super.key,
    required this.reminders,
    required this.onReminderTap,
    required this.onReminderComplete,
    required this.onReminderDelete,
  });

  @override
  Widget build(BuildContext context) {
    // Separate upcoming and completed reminders
    final upcomingReminders = reminders.where((r) => !r.isCompleted && !r.isOverdue).toList();
    final overdueReminders = reminders.where((r) => r.isOverdue && !r.isCompleted).toList();
    final completedReminders = reminders.where((r) => r.isCompleted).toList();

    if (reminders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No reminders yet',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap + to set a reminder',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView(
      children: [
        if (overdueReminders.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Overdue', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
          ),
          ...overdueReminders.map((reminder) => ReminderCard(
            reminder: reminder,
            onTap: () => onReminderTap(reminder),
            onComplete: () => onReminderComplete(reminder),
            onDelete: () => onReminderDelete(reminder),
          )),
        ],
        
        if (upcomingReminders.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Upcoming', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          ...upcomingReminders.map((reminder) => ReminderCard(
            reminder: reminder,
            onTap: () => onReminderTap(reminder),
            onComplete: () => onReminderComplete(reminder),
            onDelete: () => onReminderDelete(reminder),
          )),
        ],
        
        if (completedReminders.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Completed', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
          ),
          ...completedReminders.map((reminder) => ReminderCard(
            reminder: reminder,
            onTap: () => onReminderTap(reminder),
            onComplete: () => onReminderComplete(reminder),
            onDelete: () => onReminderDelete(reminder),
          )),
        ],
      ],
    );
  }
}