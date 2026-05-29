// lib/providers/app_state.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/workspace/workspace.dart';
import '../models/workspace_items/workspace_item.dart';
import '../models/workspace_items/task.dart';
import '../models/workspace_items/note.dart';
import '../models/workspace_items/document.dart';
import '../models/workspace_items/reminder.dart';
import '../services/api/document_api.dart';
import '../services/api/workspace_api.dart';
import '../services/api/task_api.dart';
import '../services/api/note_api.dart';

class AppState extends ChangeNotifier {
  // Workspace state
  List<Workspace> _workspaces = [];
  Workspace? _currentWorkspace;
  String _currentFilter = 'all';
  
  // Items organized by workspace
  Map<String, List<WorkspaceItem>> _workspaceItemsMap = {};
  List<Map<String, dynamic>> _recentActivities = [];

  // Getters
  List<Workspace> get workspaces => _workspaces;
  Workspace? get currentWorkspace => _currentWorkspace;
  String get currentFilter => _currentFilter;
  List<Map<String, dynamic>> get recentActivities => _recentActivities;
  
  // Get items for current workspace
  List<WorkspaceItem> get workspaceItems {
    if (_currentWorkspace == null) return [];
    print('=== GET WORKSPACE ITEMS ===');
    print('Current workspace: ${_currentWorkspace?.id}');
    print('Items in this workspace: ${_workspaceItemsMap[_currentWorkspace!.id]?.length ?? 0}');
    return _workspaceItemsMap[_currentWorkspace!.id] ?? [];
  }
  
  // Get filtered items based on current filter
  List<WorkspaceItem> get filteredWorkspaceItems {
    final items = workspaceItems;
    if (_currentFilter == 'all') return items;
    
    return items.where((item) {
      switch (_currentFilter) {
        case 'tasks':
          return item is Task;
        case 'notes':
          return item is Note;
        case 'files':
          return item is Document;
        case 'reminders':
          return item is Reminder;
        default:
          return true;
      }
    }).toList();
  }
  
  
  // Task-specific getters
  List<Task> get tasks => workspaceItems.whereType<Task>().toList();
  List<Note> get notes => workspaceItems.whereType<Note>().toList();
  List<Document> get documents => workspaceItems.whereType<Document>().toList();
  List<Reminder> get reminders => workspaceItems.whereType<Reminder>().toList();

  List<WorkspaceItem> getItemsForWorkspace(String workspaceId) {
  return _workspaceItemsMap[workspaceId] ?? [];
}
  
  int get pendingTasksCount {
    return tasks.where((t) => t.status != TaskStatus.completed).length;
  }

  AppState() {
    _loadFromStorage();
  }

  // ============ WORKSPACE MANAGEMENT ============

  void ensureDefaultWorkspace() {
    final hasGeneral = _workspaces.any((w) => w.type == WorkspaceType.general);
    if (!hasGeneral) {
      final generalWorkspace = Workspace(
        id: 'general',
        name: 'General',
        type: WorkspaceType.general,
        icon: '🏠',
        color: Colors.blue,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      _workspaces.insert(0, generalWorkspace);
      _workspaceItemsMap[generalWorkspace.id] = [];
      _saveWorkspacesToStorage();
    }
    
    if (_currentWorkspace == null && _workspaces.isNotEmpty) {
      _currentWorkspace = _workspaces.first;
    }
  }
  
  void addWorkspace(Workspace workspace) {
    _workspaces.add(workspace);
    _workspaceItemsMap[workspace.id] = [];
    _saveWorkspacesToStorage();
    _addActivity('Workspace created: ${workspace.name}');
    notifyListeners();
  }
  
  void selectWorkspace(Workspace workspace) {
    _currentWorkspace = workspace;
    _addActivity('Switched to workspace: ${workspace.name}');
    notifyListeners();
  }
  
  void updateWorkspace(String workspaceId, {String? name, String? icon, Color? color}) {
    final index = _workspaces.indexWhere((w) => w.id == workspaceId);
    if (index != -1) {
      final workspace = _workspaces[index];
      _workspaces[index] = Workspace(
        id: workspace.id,
        name: name ?? workspace.name,
        type: workspace.type,
        icon: icon ?? workspace.icon,
        color: color ?? workspace.color,
        createdAt: workspace.createdAt,
        updatedAt: DateTime.now(),
      );
      _saveWorkspacesToStorage();
      _addActivity('Workspace updated: ${_workspaces[index].name}');
      notifyListeners();
    }
  }
  
  void deleteWorkspace(String workspaceId) {
    final workspace = _workspaces.firstWhere((w) => w.id == workspaceId);
    if (workspace.type == WorkspaceType.general) {
      _addActivity('Cannot delete General workspace');
      return;
    }
    
    _workspaces.removeWhere((w) => w.id == workspaceId);
    _workspaceItemsMap.remove(workspaceId);
    
    if (_currentWorkspace?.id == workspaceId) {
      _currentWorkspace = _workspaces.first;
    }
    
    _saveWorkspacesToStorage();
    _addActivity('Workspace deleted: ${workspace.name}');
    notifyListeners();
  }
  
  void setFilter(String filter) {
    _currentFilter = filter;
    _addActivity('Filter changed to: $filter');
    notifyListeners();
  }

  // ============ WORKSPACE ITEMS CRUD ============
  
  void addWorkspaceItem(WorkspaceItem item, {String? workspaceId}) {
    final targetWorkspaceId = workspaceId ?? _currentWorkspace?.id;
    print('=== ADD WORKSPACE ITEM ===');
  print('Item title: ${item.title}');
  print('Item workspaceId from item: ${item.workspaceId}');
  print('targetWorkspaceId: $targetWorkspaceId');
  print('Current workspace: ${_currentWorkspace?.id}');
    if (targetWorkspaceId == null) return;  // FIXED: was 'targetWorkspaceId'
    
    if (!_workspaceItemsMap.containsKey(targetWorkspaceId)) {
      _workspaceItemsMap[targetWorkspaceId] = [];
    }
    
    _workspaceItemsMap[targetWorkspaceId]!.add(item);
     print('Added to workspace: $targetWorkspaceId');
    print('Total in this workspace: ${_workspaceItemsMap[targetWorkspaceId]!.length}');
    _addActivity('${item.title} added to workspace');
    _saveToStorage();
    notifyListeners();
  }

  void updateWorkspaceItem(int index, WorkspaceItem item, {String? workspaceId}) {
    final targetWorkspaceId = workspaceId ?? _currentWorkspace?.id;
    if (targetWorkspaceId == null) return;
    
    final items = _workspaceItemsMap[targetWorkspaceId];
    if (items != null && index < items.length) {
      items[index] = item;
      _addActivity('${item.title} updated');
      _saveToStorage();
      notifyListeners();
    }
  }

  void removeWorkspaceItem(int index, {String? workspaceId}) {
    final targetWorkspaceId = workspaceId ?? _currentWorkspace?.id;
    if (targetWorkspaceId == null) return;
    
    final items = _workspaceItemsMap[targetWorkspaceId];
    if (items != null && index < items.length) {
      final title = items[index].title;
      items.removeAt(index);
      _addActivity('$title removed from workspace');
      _saveToStorage();
      notifyListeners();
    }
  }
  
  // Convenience methods for specific item types
  void addTask(Task task, {String? workspaceId}) {
    addWorkspaceItem(task, workspaceId: workspaceId);
  }
  
  void addNote(Note note, {String? workspaceId}) {
    addWorkspaceItem(note, workspaceId: workspaceId);
  }
  
  void addDocument(Document document, {String? workspaceId}) {
    addWorkspaceItem(document, workspaceId: workspaceId);
  }
  
  void addReminder(Reminder reminder, {String? workspaceId}) {
    addWorkspaceItem(reminder, workspaceId: workspaceId);
  }

  // ============ ACTIVITY MANAGEMENT ============
  
  void addActivity(String description) {
    _addActivity(description);
  }

  void _addActivity(String description) {
    _recentActivities.insert(0, {
      'description': description,
      'timestamp': DateTime.now().toIso8601String(),
      'workspaceId': _currentWorkspace?.id,
      'workspaceName': _currentWorkspace?.name,
    });
    if (_recentActivities.length > 20) _recentActivities.removeLast();
    _saveActivitiesToStorage();
    notifyListeners();
  }

  // ============ PERSISTENCE METHODS ============
  
  Future<void> _saveWorkspacesToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final workspacesJson = _workspaces.map((w) => w.toJson()).toList();
    await prefs.setString('workspaces', jsonEncode(workspacesJson));
  }
  
  Future<void> _saveToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    
    final Map<String, List<Map<String, dynamic>>> allItemsJson = {};
    _workspaceItemsMap.forEach((workspaceId, items) {
      allItemsJson[workspaceId] = items.map((item) => item.toJson()).toList();
    });
    
    await prefs.setString('all_workspace_items', jsonEncode(allItemsJson));
  }

  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Load workspaces
    final workspacesJson = prefs.getString('workspaces');
    if (workspacesJson != null) {
      final List<dynamic> decoded = jsonDecode(workspacesJson);
      _workspaces = decoded.map((json) => Workspace.fromJson(json)).toList();
    }
    
    // Ensure General workspace exists
    if (_workspaces.isEmpty) {
      _createDefaultWorkspace();
    }
    
    // Load workspace items
    final allItemsJson = prefs.getString('all_workspace_items');
    if (allItemsJson != null) {
      final Map<String, dynamic> decoded = jsonDecode(allItemsJson);
      _workspaceItemsMap = {};
      decoded.forEach((workspaceId, itemsJson) {
        final items = (itemsJson as List).map((json) {
          // Determine item type by checking for unique fields
          if (json.containsKey('description') && json.containsKey('priority')) {
            return Task.fromJson(json);
          } else if (json.containsKey('content') && json.containsKey('tags')) {
            return Note.fromJson(json);
          } else if (json.containsKey('filePath') && json.containsKey('fileType')) {
            return Document.fromJson(json);
          } else if (json.containsKey('reminderTime') && json.containsKey('isRecurring')) {
            return Reminder.fromJson(json);
          } else {
            // Default fallback - create a Task
            return Task(
              id: json['id'],
              workspaceId: json['workspaceId'],
              title: json['title'],
              subtitle: json['subtitle'],
              icon: IconData(json['icon'], fontFamily: 'MaterialIcons'),
              description: '',
              priority: TaskPriority.medium,
              status: TaskStatus.pending,
              createdAt: DateTime.parse(json['createdAt']),
              updatedAt: DateTime.parse(json['updatedAt']),
            );
          }
        }).toList();
        _workspaceItemsMap[workspaceId] = items;
      });
    }
    
    // Set current workspace
    if (_workspaces.isNotEmpty && _currentWorkspace == null) {
      _currentWorkspace = _workspaces.first;
      if (!_workspaceItemsMap.containsKey(_currentWorkspace!.id)) {
        _workspaceItemsMap[_currentWorkspace!.id] = [];
      }
    }
    
    // Load activities
    final activitiesJson = prefs.getString('recent_activities');
    if (activitiesJson != null) {
      _recentActivities = List<Map<String, dynamic>>.from(jsonDecode(activitiesJson));
    }
    
    notifyListeners();
  }

  void _createDefaultWorkspace() {
    final generalWorkspace = Workspace(
      id: 'general',
      name: 'General',
      type: WorkspaceType.general,
      icon: '🏠',
      color: Colors.blue,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _workspaces.add(generalWorkspace);
    _workspaceItemsMap[generalWorkspace.id] = [];
    _saveWorkspacesToStorage();
  }

  Future<void> _saveActivitiesToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('recent_activities', jsonEncode(_recentActivities));
  }
  
  void clearAllItemsForWorkspace(String workspaceId) {
    _workspaceItemsMap[workspaceId] = [];
    _saveToStorage();
    notifyListeners();
  }

  // lib/providers/app_state.dart - Add this method at the end of the class

Future<void> loadAllDataFromBackend() async {
  try {
    // Load workspaces
    final workspacesResponse = await WorkspaceApi.getWorkspaces();
    if (workspacesResponse['success'] == true) {
      final workspacesData = workspacesResponse['data'] as List;
      _workspaces = workspacesData.map((json) => Workspace.fromJson(json)).toList();
      _saveWorkspacesToStorage();
    }
    
    // Load documents for each workspace
    for (var workspace in _workspaces) {
      final docsResponse = await DocumentApi.getDocuments(workspaceId: workspace.id);
      if (docsResponse['success'] == true) {
        final documents = docsResponse['data'] as List;
        if (!_workspaceItemsMap.containsKey(workspace.id)) {
          _workspaceItemsMap[workspace.id] = [];
        }
        for (var docJson in documents) {
          final document = Document.fromJson(docJson);
          final exists = _workspaceItemsMap[workspace.id]!.any((item) => item.id == document.id);
          if (!exists) {
            _workspaceItemsMap[workspace.id]!.add(document);
          }
        }
      }
    }
    
    // Load tasks for each workspace
    for (var workspace in _workspaces) {
      final tasksResponse = await TaskApi.getTasks(workspaceId: workspace.id);
      if (tasksResponse['success'] == true) {
        final tasks = tasksResponse['data'] as List;
        if (!_workspaceItemsMap.containsKey(workspace.id)) {
          _workspaceItemsMap[workspace.id] = [];
        }
        for (var taskJson in tasks) {
          final task = Task.fromJson(taskJson);
          final exists = _workspaceItemsMap[workspace.id]!.any((item) => item.id == task.id);
          if (!exists) {
            _workspaceItemsMap[workspace.id]!.add(task);
          }
        }
      }
    }
    
    // Load notes for each workspace
    for (var workspace in _workspaces) {
      final notesResponse = await NoteApi.getNotes(workspaceId: workspace.id);
      if (notesResponse['success'] == true) {
        final notes = notesResponse['data'] as List;
        if (!_workspaceItemsMap.containsKey(workspace.id)) {
          _workspaceItemsMap[workspace.id] = [];
        }
        for (var noteJson in notes) {
          final note = Note.fromJson(noteJson);
          final exists = _workspaceItemsMap[workspace.id]!.any((item) => item.id == note.id);
          if (!exists) {
            _workspaceItemsMap[workspace.id]!.add(note);
          }
        }
      }
    }
    
    _saveToStorage();
    notifyListeners();
  } catch (e) {
    debugPrint('Error loading data from backend: $e');
  }
}
}