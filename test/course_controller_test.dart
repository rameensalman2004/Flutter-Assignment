import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/controllers/course_controller.dart';
import 'package:student_app/enums/request_status.dart';
import 'package:student_app/models/course_model.dart';
import 'package:student_app/repositories/course_repository.dart';
import 'package:student_app/services/course_api_service.dart';

/// A fake [CourseRepository] used to test [CourseController] in isolation,
/// without touching real HTTP calls or Hive local storage.
class _FakeCourseRepository extends CourseRepository {
  bool shouldFailFetch = false;
  bool shouldFailMutations = false;
  bool nextFetchIsFromCache = false;
  List<Map<String, dynamic>> persisted = [];

  @override
  Future<CourseFetchResult> getCourses() async {
    if (shouldFailFetch) {
      throw CourseApiException('Network error');
    }
    return CourseFetchResult(
      courses: [
        CourseModel(id: 1, title: 'Course One', description: 'Desc one'),
        CourseModel(id: 2, title: 'Course Two', description: 'Desc two'),
      ],
      isFromCache: nextFetchIsFromCache,
    );
  }

  @override
  Future<CourseModel> addCourse(CourseModel course) async {
    if (shouldFailMutations) throw CourseApiException('Network error');
    return course.copyWith(id: 101);
  }

  @override
  Future<CourseModel> updateCourse(CourseModel course) async {
    if (shouldFailMutations) throw CourseApiException('Network error');
    return course;
  }

  @override
  Future<void> deleteCourse(int id) async {
    if (shouldFailMutations) throw CourseApiException('Network error');
  }

  @override
  Future<void> persistCourses(List<CourseModel> courses) async {
    persisted = courses.map((c) => c.toJson()).toList();
  }

  @override
  Future<DateTime?> getLastSyncedAt() async => DateTime(2026, 1, 1);
}

void main() {
  late _FakeCourseRepository fakeRepository;
  late CourseController controller;

  setUp(() {
    fakeRepository = _FakeCourseRepository();
    controller = CourseController(repository: fakeRepository);
  });

  test('fetchCourses populates courses and sets status to success', () async {
    await controller.fetchCourses();

    expect(controller.status, RequestStatus.success);
    expect(controller.courses.length, 2);
    expect(controller.courses.first.title, 'Course One');
    expect(controller.isOffline, isFalse);
  });

  test('fetchCourses sets status to error when repository throws', () async {
    fakeRepository.shouldFailFetch = true;
    await controller.fetchCourses();

    expect(controller.status, RequestStatus.error);
    expect(controller.errorMessage, isNotNull);
  });

  test('fetchCourses surfaces isOffline when data came from cache', () async {
    fakeRepository.nextFetchIsFromCache = true;
    await controller.fetchCourses();

    expect(controller.status, RequestStatus.success);
    expect(controller.isOffline, isTrue);
  });

  test('search filters the in-memory course list without refetching', () async {
    await controller.fetchCourses();
    controller.search('One');

    expect(controller.courses.length, 1);
    expect(controller.courses.first.title, 'Course One');

    controller.search('');
    expect(controller.courses.length, 2);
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

  test('updateCourse applies optimistically and keeps the change on success', () async {
    await controller.fetchCourses();
    final target = controller.courses.first;

    final success = await controller.updateCourse(target.copyWith(title: 'Updated Title'));

    expect(success, isTrue);
    expect(controller.courses.first.title, 'Updated Title');
    expect(controller.courses.length, 2);
  });

  test('updateCourse rolls back the optimistic change on failure', () async {
    await controller.fetchCourses();
    final target = controller.courses.first;
    final originalTitle = target.title;
    fakeRepository.shouldFailMutations = true;

    final success = await controller.updateCourse(target.copyWith(title: 'Should Not Stick'));

    expect(success, isFalse);
    expect(controller.courses.first.title, originalTitle);
    expect(controller.errorMessage, isNotNull);
  });

  test('deleteCourse removes the course from the list on success', () async {
    await controller.fetchCourses();
    final idToDelete = controller.courses.first.id!;

    final success = await controller.deleteCourse(idToDelete);

    expect(success, isTrue);
    expect(controller.courses.any((c) => c.id == idToDelete), isFalse);
    expect(controller.courses.length, 1);
  });

  test('deleteCourse rolls back (re-inserts) the course on failure', () async {
    await controller.fetchCourses();
    final target = controller.courses.first;
    fakeRepository.shouldFailMutations = true;

    final success = await controller.deleteCourse(target.id!);

    expect(success, isFalse);
    expect(controller.courses.any((c) => c.id == target.id), isTrue);
    expect(controller.courses.length, 2);
    expect(controller.errorMessage, isNotNull);
  });
}
