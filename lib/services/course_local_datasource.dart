import 'package:hive/hive.dart';

import '../models/course_model.dart';

/// Local persistence for courses, backed by [Hive].
///
/// This is the only class in the app that knows about Hive, box names, or
/// how course data is encoded for local storage. It mirrors the role
/// [CourseApiService] plays for the network: a thin, swappable data
/// source that the repository composes with.
///
/// No Hive `TypeAdapter`/code generation is required -- courses are
/// stored as plain `Map<String, dynamic>` (via [CourseModel.toJson]),
/// which Hive supports natively.
class CourseLocalDataSource {
  static const String boxName = 'courses_box';
  static const String _coursesKey = 'cached_courses';
  static const String _lastSyncedKey = 'last_synced_at';

  Future<Box> _openBox() => Hive.openBox(boxName);

  /// Returns the most recently cached course list, or an empty list if
  /// nothing has been cached yet.
  Future<List<CourseModel>> getCachedCourses() async {
    final box = await _openBox();
    final raw = box.get(_coursesKey) as List<dynamic>?;
    if (raw == null) return [];

    return raw
        .map((e) => CourseModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Overwrites the local cache with [courses] and records the sync time.
  Future<void> cacheCourses(List<CourseModel> courses) async {
    final box = await _openBox();
    await box.put(_coursesKey, courses.map((c) => c.toJson()).toList());
    await box.put(_lastSyncedKey, DateTime.now().toIso8601String());
  }

  /// The timestamp of the last successful cache write (i.e. the last
  /// successful sync with the API), or `null` if never synced.
  Future<DateTime?> getLastSyncedAt() async {
    final box = await _openBox();
    final raw = box.get(_lastSyncedKey) as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  /// Clears all locally cached course data.
  Future<void> clearCache() async {
    final box = await _openBox();
    await box.clear();
  }
}
