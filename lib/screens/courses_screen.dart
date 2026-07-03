import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/course_controller.dart';
import '../enums/request_status.dart';
import '../models/course_model.dart';
import 'course_form_screen.dart';

/// Displays the live course list fetched from the JSONPlaceholder API
/// and exposes Create / Update / Delete entry points for each course.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  @override
  void initState() {
    super.initState();
    // Kick off the initial GET request once the widget is mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseController>().fetchCourses();
    });
  }

  Future<void> _confirmDelete(CourseModel course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Course'),
        content: Text('Are you sure you want to delete "${course.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true || course.id == null) return;

    final success = await context.read<CourseController>().deleteCourse(course.id!);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Course deleted' : 'Failed to delete course'),
        backgroundColor: success ? Colors.green : Colors.red,
      ),
    );
  }

  Future<void> _openAddForm() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CourseFormScreen()),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Course added'), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _openEditForm(CourseModel course) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CourseFormScreen(existingCourse: course)),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Course updated'), backgroundColor: Colors.green),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<CourseController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Courses')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddForm,
        tooltip: 'Add Course',
        child: const Icon(Icons.add),
      ),
      body: _buildBody(controller),
    );
  }

  Widget _buildBody(CourseController controller) {
    switch (controller.status) {
      case RequestStatus.idle:
      case RequestStatus.loading:
        return const Center(child: CircularProgressIndicator());

      case RequestStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage ?? 'Something went wrong',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => controller.fetchCourses(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        );

      case RequestStatus.success:
        if (controller.courses.isEmpty) {
          return const Center(child: Text('No courses yet. Tap + to add one.'));
        }
        return RefreshIndicator(
          onRefresh: controller.fetchCourses,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: controller.courses.length,
            itemBuilder: (context, index) {
              final course = controller.courses[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: CircleAvatar(
                    backgroundColor: Colors.indigo.withOpacity(0.15),
                    child: Text('${course.id}', style: const TextStyle(fontSize: 12)),
                  ),
                  title: Text(
                    course.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    course.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit',
                        onPressed: () => _openEditForm(course),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: 'Delete',
                        onPressed: () => _confirmDelete(course),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
    }
  }
}
