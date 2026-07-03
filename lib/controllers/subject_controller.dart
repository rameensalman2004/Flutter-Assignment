import 'package:flutter/material.dart';

import '../models/subject_model.dart';

/// Controller/service layer that exposes the list of subjects shown on
/// the Dashboard. In a real app this would fetch data from a REST API or
/// local database; it's kept as static in-memory data here to keep the
/// focus on architecture and navigation.
class SubjectController extends ChangeNotifier {
  final List<SubjectModel> subjects = const [
    SubjectModel(
      name: 'Mobile App Development',
      description:
          'Learn to design and build cross-platform mobile applications '
          'using Flutter and Dart. Covers UI/UX principles, state '
          'management, working with APIs, and publishing apps to app '
          'stores.',
      schedule: 'Mon & Wed, 10:00 AM - 11:30 AM',
      icon: Icons.phone_android,
      color: Colors.indigo,
    ),
    SubjectModel(
      name: 'Software Re-engineering',
      description:
          'Explore techniques for analyzing, restructuring, and '
          'modernizing legacy software systems to improve '
          'maintainability, performance, and long-term reliability.',
      schedule: 'Tue & Thu, 1:00 PM - 2:30 PM',
      icon: Icons.build_circle_outlined,
      color: Colors.teal,
    ),
    SubjectModel(
      name: 'Management Information Systems (MIS)',
      description:
          'Study how organizations design and use information systems '
          'to support decision-making, coordination, and day-to-day '
          'operational efficiency across departments.',
      schedule: 'Fri, 9:00 AM - 12:00 PM',
      icon: Icons.insights_outlined,
      color: Colors.deepOrange,
    ),
  ];
}
