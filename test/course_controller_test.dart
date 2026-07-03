import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/controllers/course_controller.dart';
import 'package:student_app/enums/request_status.dart';
import 'package:student_app/models/course_model.dart';
import 'package:student_app/services/course_api_service.dart';

/// A fake [CourseApiService] used to test [CourseController] without
/// making real network calls.
class _FakeCourseApiService implements CourseApiService {
  bool shouldFail = false;

  @override
  Future<List<CourseModel>> fetchCourses({int limit = 10}) async {
    if (shouldFail) throw CourseApiException('Network error');
    return [
      CourseModel(id: 1, title: 'Course One', description: 'Desc one'),
      CourseModel(id: 2, title: 'Course Two', description: 'Desc two'),
    ];
  }

  @override
  Future<CourseModel> createCourse(CourseModel course) async {
    if (shouldFail) throw CourseApiException('Network error');
    return course.copyWith(id: 101);
  }

  @override
  Future<CourseModel> updateCourse(CourseModel course) async {
    if (shouldFail) throw CourseApiException('Network error');
    return course;
  }

  @override
  Future<void> deleteCourse(int id) async {
    if (shouldFail) throw CourseApiException('Network error');
  }
}

void main() {
  late _FakeCourseApiService fakeService;
  late CourseController controller;

  setUp(() {
    fakeService = _FakeCourseApiService();
    controller = CourseController(service: fakeService);
  });

  test('fetchCourses populates courses and sets status to success', () async {
    await controller.fetchCourses();

    expect(controller.status, RequestStatus.success);
    expect(controller.courses.length, 2);
    expect(controller.courses.first.title, 'Course One');
  });

  test('fetchCourses sets status to error on failure', () async {
    fakeService.shouldFail = true;
    await controller.fetchCourses();

    expect(controller.status, RequestStatus.error);
    expect(controller.errorMessage, isNotNull);
  });

  test('addCourse prepends the new course to the list', () async {
    await controller.fetchCourses();
    final success = await controller.addCourse(
      title: 'New Course',
      description: 'New Description',
    );

    expect(success, isTrue);
    expect(controller.courses.first.title, 'New Course');
    expect(controller.courses.length, 3);
  });

  test('updateCourse replaces the matching course in place', () async {
    await controller.fetchCourses();
    final target = controller.courses.first;

    final success = await controller.updateCourse(
      target.copyWith(title: 'Updated Title'),
    );

    expect(success, isTrue);
    expect(controller.courses.first.title, 'Updated Title');
    expect(controller.courses.length, 2);
  });

  test('deleteCourse removes the course from the list', () async {
    await controller.fetchCourses();
    final idToDelete = controller.courses.first.id!;

    final success = await controller.deleteCourse(idToDelete);

    expect(success, isTrue);
    expect(controller.courses.any((c) => c.id == idToDelete), isFalse);
    expect(controller.courses.length, 1);
  });
}
