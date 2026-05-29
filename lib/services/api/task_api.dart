// lib/services/api/task_api.dart
import 'api_services.dart';

class TaskApi {
  static Future<Map<String, dynamic>> getTasks({String? workspaceId}) async {
    return await ApiService.getTasks(workspaceId: workspaceId);
  }
  
  static Future<Map<String, dynamic>> createTask({
    required String title,
    String? description,
    String priority = 'medium',
    String? dueDate,
    required String workspaceId,
  }) async {
    return await ApiService.createTask(
      workspaceId: workspaceId,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate != null ? DateTime.tryParse(dueDate) : null,
    );
  }
  
  static Future<Map<String, dynamic>> updateTask({
    required String taskId,
    String? title,
    String? description,
    String? priority,
    String? status,
    String? dueDate,
  }) async {
    return await ApiService.updateTask(
      taskId: taskId,
      title: title,
      description: description,
      priority: priority,
      status: status,
      dueDate: dueDate != null ? DateTime.tryParse(dueDate) : null,
    );
  }
  
  static Future<Map<String, dynamic>> deleteTask(String taskId) async {
    return await ApiService.deleteTask(taskId);
  }
  
  static Future<Map<String, dynamic>> completeTask(String taskId) async {
    return await ApiService.updateTask(taskId: taskId, status: 'completed');
  }
}