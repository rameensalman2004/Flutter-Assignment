import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:student_app/models/course_model.dart';
import 'package:student_app/services/course_local_datasource.dart';

void main() {
  late Directory tempDir;
  late CourseLocalDataSource dataSource;

  setUp(() async {
    // Use Hive.init (not initFlutter) with a temp directory so these tests
    // run in plain Dart without needing platform channels/path_provider.
    tempDir = await Directory.systemTemp.createTemp('hive_test_');
    Hive.init(tempDir.path);
    dataSource = CourseLocalDataSource();
  });

  tearDown(() async {
    await Hive.deleteBoxFromDisk(CourseLocalDataSource.boxName);
    await tempDir.delete(recursive: true);
  });

  test('getCachedCourses returns an empty list when nothing has been cached', () async {
    final result = await dataSource.getCachedCourses();
    expect(result, isEmpty);
  });

  test('cacheCourses persists data that getCachedCourses can read back', () async {
    final courses = [
      CourseModel(id: 1, title: 'Course One', description: 'Desc one'),
      CourseModel(id: 2, title: 'Course Two', description: 'Desc two'),
    ];

    await dataSource.cacheCourses(courses);
    final result = await dataSource.getCachedCourses();

    expect(result.length, 2);
    expect(result.first.title, 'Course One');
    expect(result.last.title, 'Course Two');
  });

  test('cacheCourses records a lastSyncedAt timestamp', () async {
    expect(await dataSource.getLastSyncedAt(), isNull);

    await dataSource.cacheCourses([
      CourseModel(id: 1, title: 'Course One', description: 'Desc one'),
    ]);

    final syncedAt = await dataSource.getLastSyncedAt();
    expect(syncedAt, isNotNull);
    expect(syncedAt!.difference(DateTime.now()).inMinutes.abs() < 1, isTrue);
  });

  test('clearCache empties the cached course list', () async {
    await dataSource.cacheCourses([
      CourseModel(id: 1, title: 'Course One', description: 'Desc one'),
    ]);
    expect(await dataSource.getCachedCourses(), isNotEmpty);

    await dataSource.clearCache();
    expect(await dataSource.getCachedCourses(), isEmpty);
  });
}
