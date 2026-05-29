// lib/screens/workspace_items/reminder_card.dart
import 'package:flutter/material.dart';
import '../../../models/workspace_items/reminder.dart';
import '../../../themes/app_colors.dart';
import '../../../widgets/glass/glass_card.dart';

class ReminderCard extends StatelessWidget {
  final Reminder reminder;
  final VoidCallback onTap;
  final VoidCallback? onComplete;
  final VoidCallback? onDelete;

  const ReminderCard({
    super.key,
    required this.reminder,
    required this.onTap,
    this.onComplete,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final secondaryText = Theme.of(context).textTheme.bodyMedium?.color;
    final isOverdue = reminder.isOverdue;
    final isUpcoming = reminder.isUpcoming;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.aiCyan.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              reminder.isCompleted ? Icons.alarm_off : Icons.alarm,
              color: AppColors.aiCyan,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder.title,
                  style: TextStyle(
                    color: reminder.isCompleted ? secondaryText : textColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    decoration: reminder.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reminder.formattedDateTime,
                  style: TextStyle(
                    color: isOverdue ? Colors.red : secondaryText,
                    fontSize: 12,
                  ),
                ),
                if (isOverdue && !reminder.isCompleted)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Overdue',
                      style: TextStyle(color: Colors.red, fontSize: 10),
                    ),
                  ),
              ],
            ),
          ),
          if (onComplete != null && !reminder.isCompleted)
            IconButton(
              icon: const Icon(Icons.check_circle_outline, size: 20),
              color: Colors.green,
              onPressed: onComplete,
            ),
          if (onDelete != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              color: Colors.red.shade300,
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}