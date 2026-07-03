import 'package:flutter/material.dart';

/// Data model representing a course/subject shown on the dashboard
/// and detail screens.
class SubjectModel {
  final String name;
  final String description;
  final String schedule;
  final IconData icon;
  final Color color;

  const SubjectModel({
    required this.name,
    required this.description,
    required this.schedule,
    required this.icon,
    required this.color,
  });
}
