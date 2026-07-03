import '../models/course_model.dart';
import '../services/course_api_service.dart';
import '../services/course_local_datasource.dart';

/// Result of a [CourseRepository.getCourses] call, indicating both the
/// data and whether it came from the network or the local cache -- so the
/// UI can show an "offline / showing cached data" indicator when needed.
class CourseFetchResult {
  final List<CourseModel> courses;
  final bool isFromCache;

  const CourseFetchResult({required this.courses, required this.isFromCache});
}

/// Repository layer sitting between state management (the controller) and
/// the two data sources: the remote [CourseApiService] and the local
/// [CourseLocalDataSource] (Hive cache).
///
/// This is the *only* class that decides "network or cache?" -- neither
/// the controller nor the UI make that call. The intended data flow is:
///
/// ```
/// UI -> CourseController (state) -> CourseRepository -> CourseApiService (HTTP)
///                                                     -> CourseLocalDataSource (Hive)
/// ```
///
/// Offline strategy ("cache-first-on-failure"): every read tries the
/// network first (so data is as fresh as possible when online) and, only
/// if that fails for any reason (no connectivity, timeout, server error),
/// falls back to whatever was last cached locally. Every successful
/// network read re-caches the result, which is what keeps the local copy
/// "synchronized when internet is available" per the assignment brief.
class CourseRepository {
  CourseRepository({
    CourseApiService? apiService,
    CourseLocalDataSource? localDataSource,
  })  : _apiService = apiService ?? CourseApiService(),
        _localDataSource = localDataSource ?? CourseLocalDataSource();

  final CourseApiService _apiService;
  final CourseLocalDataSource _localDataSource;

  /// READ. Tries the network first; falls back to the local cache if the
  /// network call fails and a cache exists. Rethrows the original error
  /// only when there is no cached data to fall back on (e.g. first-ever
  /// launch with no connectivity).
  Future<CourseFetchResult> getCourses() async {
    try {
      final fresh = await _apiService.fetchCourses();
      await _localDataSource.cacheCourses(fresh);
      return CourseFetchResult(courses: fresh, isFromCache: false);
    } catch (e) {
      final cached = await _localDataSource.getCachedCourses();
      if (cached.isNotEmpty) {
        return CourseFetchResult(courses: cached, isFromCache: true);
      }
      rethrow;
    }
  }

  /// CREATE. Requires connectivity (JSONPlaceholder must be reached to
  /// mint a resource); the controller applies optimistic UI around this.
  Future<CourseModel> addCourse(CourseModel course) => _apiService.createCourse(course);

  /// UPDATE. Requires connectivity; the controller applies optimistic UI
  /// (apply locally first, roll back if this throws) around this call.
  Future<CourseModel> updateCourse(CourseModel course) => _apiService.updateCourse(course);

  /// DELETE. Requires connectivity; the controller applies optimistic UI
  /// (remove locally first, roll back if this throws) around this call.
  Future<void> deleteCourse(int id) => _apiService.deleteCourse(id);

  /// Persists the given (already-mutated) list as the new local cache
  /// snapshot, keeping offline reads in sync with the latest known state
  /// after a successful create/update/delete.
  Future<void> persistCourses(List<CourseModel> courses) =>
      _localDataSource.cacheCourses(courses);

  Future<DateTime?> getLastSyncedAt() => _localDataSource.getLastSyncedAt();

  Future<void> clearCache() => _localDataSource.clearCache();
}
