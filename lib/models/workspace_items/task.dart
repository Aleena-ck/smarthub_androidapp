// lib/models/workspace_items/task.dart
import 'package:flutter/material.dart';
import 'workspace_item.dart';

class Task extends WorkspaceItem {
  final String description;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? dueDate;
  final DateTime? reminderAt;

  Task({
    required super.id,
    required super.workspaceId,
    required super.title,
    required super.subtitle,
    required super.icon,
    required this.description,
    required this.priority,
    required this.status,
    this.dueDate,
    this.reminderAt,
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
    'description': description,
    'priority': priority.index,
    'status': status.index,
    'dueDate': dueDate?.toIso8601String(),
    'reminderAt': reminderAt?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  // ✅ ADD THIS FACTORY METHOD
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      workspaceId: json['workspaceId'],
      title: json['title'],
      subtitle: json['subtitle'],
      icon: IconData(json['icon'], fontFamily: 'MaterialIcons'),
      description: json['description'] ?? '',
      priority: TaskPriority.values[json['priority']],
      status: TaskStatus.values[json['status']],
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate']) : null,
      reminderAt: json['reminderAt'] != null ? DateTime.parse(json['reminderAt']) : null,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  bool get isOverdue => dueDate != null && dueDate!.isBefore(DateTime.now()) && status != TaskStatus.completed;
  bool get isCompleted => status == TaskStatus.completed;
}

enum TaskPriority { low, medium, high }
enum TaskStatus { pending, inProgress, completed, archived }

extension TaskPriorityExtension on TaskPriority {
  String get displayName {
    switch (this) {
      case TaskPriority.low: return 'Low';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.high: return 'High';
    }
  }
  Color get color {
    switch (this) {
      case TaskPriority.low: return Colors.green;
      case TaskPriority.medium: return Colors.orange;
      case TaskPriority.high: return Colors.red;
    }
  }
}