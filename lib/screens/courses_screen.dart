import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/course_controller.dart';
import '../enums/request_status.dart';
import '../models/course_model.dart';
import 'course_form_screen.dart';

/// Displays the course list (network-first, offline-cache-fallback via
/// [CourseController]) and exposes Create / Update / Delete entry points.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Kick off the initial fetch once the widget is mounted.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CourseController>().fetchCourses();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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

    // Optimistic: the item disappears from the list immediately (see
    // CourseController.deleteCourse); this call just reports the final
    // outcome and lets the controller roll back on failure.
    final success = await context.read<CourseController>().deleteCourse(course.id!);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success ? 'Course deleted' : 'Failed to delete course — restored'),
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

  String _formatSyncTime(DateTime? time) {
    if (time == null) return 'never';
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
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
      body: Column(
        children: [
          if (controller.isOffline) _OfflineBanner(syncedLabel: _formatSyncTime(controller.lastSyncedAt)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => context.read<CourseController>().search(value),
              decoration: InputDecoration(
                hintText: 'Search courses...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          context.read<CourseController>().search('');
                        },
                      ),
              ),
            ),
          ),
          Expanded(child: _buildBody(controller)),
        ],
      ),
    );
  }

  Widget _buildBody(CourseController controller) {
    switch (controller.status) {
      case RequestStatus.idle:
      case RequestStatus.loading:
        return const _CoursesLoadingSkeleton();

      case RequestStatus.error:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text(
                  controller.errorMessage ?? 'Something went wrong',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'No cached data is available yet either.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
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
          final isSearching = controller.searchQuery.trim().isNotEmpty;
          return Center(
            child: Text(
              isSearching
                  ? 'No courses match "${controller.searchQuery}"'
                  : 'No courses yet. Tap + to add one.',
              textAlign: TextAlign.center,
            ),
          );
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

/// Banner shown when the list currently on screen came from the local
/// Hive cache rather than a live network response.
class _OfflineBanner extends StatelessWidget {
  final String syncedLabel;

  const _OfflineBanner({required this.syncedLabel});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.amber.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18, color: Colors.black87),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Showing cached data (last synced $syncedLabel). Pull to refresh to try again.',
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple skeleton-style loading placeholder shown while the initial
/// fetch is in flight, instead of a bare spinner.
class _CoursesLoadingSkeleton extends StatelessWidget {
  const _CoursesLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) => Container(
        height: 78,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
