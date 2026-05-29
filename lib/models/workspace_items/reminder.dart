// lib/models/workspace_items/reminder.dart
import 'package:flutter/material.dart';
import 'workspace_item.dart';

class Reminder extends WorkspaceItem {
  final DateTime reminderTime;
  final bool isRecurring;
  final String? recurrenceRule;
  final bool isCompleted;

  Reminder({
    required super.id,
    required super.workspaceId,
    required super.title,
    required super.subtitle,
    required super.icon,
    required this.reminderTime,
    this.isRecurring = false,
    this.recurrenceRule,
    this.isCompleted = false,
    required super.createdAt,
    required super.updatedAt,
  });

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'title': title,
    'subtitle': subtitle,
    'icon': icon.codePoint,
    'reminderTime': reminderTime.toIso8601String(),
    'isRecurring': isRecurring,
    'recurrenceRule': recurrenceRule,
    'isCompleted': isCompleted,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'],
      workspaceId: json['workspaceId'],
      title: json['title'],
      subtitle: json['subtitle'],
      icon: IconData(json['icon'], fontFamily: 'MaterialIcons'),
      reminderTime: DateTime.parse(json['reminderTime']),
      isRecurring: json['isRecurring'] ?? false,
      recurrenceRule: json['recurrenceRule'],
      isCompleted: json['isCompleted'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }
  
  bool get isUpcoming => reminderTime.isAfter(DateTime.now()) && !isCompleted;
  bool get isOverdue => reminderTime.isBefore(DateTime.now()) && !isCompleted;
  
  // ADD THIS GETTER
  String get formattedDateTime {
    return '${reminderTime.day}/${reminderTime.month}/${reminderTime.year} at ${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}';
  }
  
  String get timeRemaining {
    if (isCompleted) return 'Completed';
    if (isOverdue) return 'Overdue';
    
    final difference = reminderTime.difference(DateTime.now());
    if (difference.inDays > 0) return 'in ${difference.inDays} day${difference.inDays > 1 ? 's' : ''}';
    if (difference.inHours > 0) return 'in ${difference.inHours} hour${difference.inHours > 1 ? 's' : ''}';
    if (difference.inMinutes > 0) return 'in ${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''}';
    return 'now';
  }

  String get formattedTime {
    return '${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}';
  }

  String get formattedDate {
    return '${reminderTime.day}/${reminderTime.month}/${reminderTime.year}';
  }
}