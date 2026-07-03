import 'package:flutter/foundation.dart';

import '../enums/request_status.dart';
import '../models/course_model.dart';
import '../repositories/course_repository.dart';

/// Controller/state-management layer for course CRUD.
///
/// Architecture: `UI -> CourseController (this class) -> CourseRepository
/// -> {CourseApiService, CourseLocalDataSource}`. Screens read `courses`,
/// `status`, `errorMessage`, `isOffline`, and `lastSyncedAt`, and call the
/// mutation methods below -- they never talk to the repository, the API
/// service, or Hive directly.
///
/// Update and delete are applied **optimistically**: the local state is
/// mutated immediately (so the UI feels instant), then the request is
/// sent; if it fails, the change is rolled back and an error is surfaced.
class CourseController extends ChangeNotifier {
  CourseController({CourseRepository? repository})
      : _repository = repository ?? CourseRepository();

  final CourseRepository _repository;

  List<CourseModel> _courses = [];
  List<CourseModel> _filteredCourses = [];
  RequestStatus _status = RequestStatus.idle;
  String? _errorMessage;
  bool _isOffline = false;
  DateTime? _lastSyncedAt;
  String _searchQuery = '';

  // JSONPlaceholder is a fake API (see CourseApiService docs): POST always
  // returns id 101, so newly-added courses are given a locally-unique id
  // to avoid collisions within the session.
  int _localIdSequence = 1000;

  /// The (optionally search-filtered) course list the UI should render.
  List<CourseModel> get courses => List.unmodifiable(_filteredCourses);
  RequestStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// True when the currently displayed data came from the local Hive
  /// cache rather than a live network response (i.e. the last network
  /// attempt failed and we fell back to what was last synced).
  bool get isOffline => _isOffline;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String get searchQuery => _searchQuery;

  /// READ -- fetches courses via the repository (network-first, cache
  /// fallback) and updates loading/success/error state accordingly.
  Future<void> fetchCourses() async {
    _status = RequestStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.getCourses();
      _courses = result.courses;
      _isOffline = result.isFromCache;
      _lastSyncedAt = await _repository.getLastSyncedAt();
      _applyFilter();
      _status = RequestStatus.success;
    } catch (e) {
      _status = RequestStatus.error;
      _errorMessage = e.toString();
    }

    notifyListeners();
  }

  /// Filters the currently loaded courses by title/description. Does not
  /// touch the network or cache -- purely an in-memory UI filter.
  void search(String query) {
    _searchQuery = query;
    _applyFilter();
    notifyListeners();
  }

  void _applyFilter() {
    if (_searchQuery.trim().isEmpty) {
      _filteredCourses = List.of(_courses);
      return;
    }
    final q = _searchQuery.trim().toLowerCase();
    _filteredCourses = _courses
        .where((c) =>
            c.title.toLowerCase().contains(q) ||
            c.description.toLowerCase().contains(q))
        .toList();
  }

  /// CREATE. Not optimistic (there's no "existing" state to show before
  /// the id is known), but still fast: the UI shows a spinner on the
  /// submit button while this resolves, per the form screen.
  Future<bool> addCourse({required String title, required String description}) async {
    try {
      final created = await _repository.addCourse(
        CourseModel(title: title, description: description),
      );
      final localCourse = created.copyWith(id: ++_localIdSequence);

      _courses = [localCourse, ..._courses];
      _applyFilter();
      await _repository.persistCourses(_courses);

      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// UPDATE with optimistic UI: the edited course replaces the old one in
  /// local state *immediately*, before the network call resolves. If the
  /// request fails, the previous value is restored (rollback).
  Future<bool> updateCourse(CourseModel updatedCourse) async {
    final index = _courses.indexWhere((c) => c.id == updatedCourse.id);
    if (index == -1) {
      _errorMessage = 'Course not found';
      notifyListeners();
      return false;
    }

    final previous = _courses[index];

    // Optimistic apply.
    _courses = List.of(_courses)..[index] = updatedCourse;
    _applyFilter();
    notifyListeners();

    try {
      final serverResult = await _repository.updateCourse(updatedCourse);
      _courses = List.of(_courses)..[index] = serverResult.copyWith(id: updatedCourse.id);
      _applyFilter();
      await _repository.persistCourses(_courses);

      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      // Rollback.
      _courses = List.of(_courses)..[index] = previous;
      _applyFilter();
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// DELETE with optimistic UI: the course disappears from local state
  /// *immediately*. If the request fails, it's re-inserted at its
  /// original position (rollback).
  Future<bool> deleteCourse(int id) async {
    final index = _courses.indexWhere((c) => c.id == id);
    if (index == -1) {
      _errorMessage = 'Course not found';
      notifyListeners();
      return false;
    }

    final removed = _courses[index];

    // Optimistic apply.
    _courses = List.of(_courses)..removeAt(index);
    _applyFilter();
    notifyListeners();

    try {
      await _repository.deleteCourse(id);
      await _repository.persistCourses(_courses);

      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      // Rollback: re-insert at the original position.
      _courses = List.of(_courses)..insert(index, removed);
      _applyFilter();
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
