import 'package:flutter/foundation.dart';

import '../enums/request_status.dart';
import '../models/course_model.dart';
import '../services/course_api_service.dart';

/// Controller/state layer for course CRUD operations. Screens talk only
/// to this controller -- never to [CourseApiService] directly -- and
/// react to [status] / [courses] / [errorMessage] via [ChangeNotifier].
class CourseController extends ChangeNotifier {
  CourseController({CourseApiService? service})
      : _service = service ?? CourseApiService();

  final CourseApiService _service;

  List<CourseModel> _courses = [];
  RequestStatus _status = RequestStatus.idle;
  String? _errorMessage;

  // JSONPlaceholder is a "fake" REST API: it validates and echoes back
  // requests but never actually persists changes server-side. A POST
  // always returns `id: 101`, and a subsequent GET will never include
  // items you created. To make Create/Update/Delete still behave
  // correctly *within this app session*, we treat the service's response
  // as confirmation that the request succeeded, then update our own
  // local `_courses` list optimistically -- assigning freshly-created
  // items a locally-unique id so multiple additions don't collide.
  int _localIdSequence = 1000;

  List<CourseModel> get courses => List.unmodifiable(_courses);
  RequestStatus get status => _status;
  String? get errorMessage => _errorMessage;

  /// READ -- fetches the course list from the API.
  Future<void> fetchCourses() async {
    _status = RequestStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _service.fetchCourses();
      _courses = result;
      _status = RequestStatus.success;
    } catch (e) {
      _status = RequestStatus.error;
      _errorMessage = e.toString();
    }

    notifyListeners();
  }

  /// CREATE -- adds a new course via the API, then updates local state.
  Future<bool> addCourse({required String title, required String description}) async {
    try {
      final created = await _service.createCourse(
        CourseModel(title: title, description: description),
      );

      final localCourse = created.copyWith(id: _nextLocalId());
      _courses = [localCourse, ..._courses];
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  int _nextLocalId() => ++_localIdSequence;

  /// UPDATE -- edits an existing course via the API, then updates local state.
  Future<bool> updateCourse(CourseModel course) async {
    try {
      final updated = await _service.updateCourse(course);
      final index = _courses.indexWhere((c) => c.id == course.id);

      if (index != -1) {
        // Keep our own stable local id; the fake API doesn't reliably
        // echo back a matching one for ids it doesn't actually store.
        _courses[index] = updated.copyWith(id: course.id);
      }

      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// DELETE -- removes a course via the API, then updates local state.
  Future<bool> deleteCourse(int id) async {
    try {
      await _service.deleteCourse(id);
      _courses = _courses.where((c) => c.id != id).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }
}
