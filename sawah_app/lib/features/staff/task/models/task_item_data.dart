import 'package:flutter/material.dart';

enum TaskStatus { pending, inProgress, completed }

class TaskItemData {
  final String title;
  final String plot;
  final String dueLabel;
  final TaskStatus status;
  final Color color;

  TaskItemData({
    required this.title,
    required this.plot,
    required this.dueLabel,
    required this.status,
    required this.color,
  });
}
