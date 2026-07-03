import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/course_model.dart';

/// Thrown when a [CourseApiService] request fails.
class CourseApiException implements Exception {
  final String message;
  CourseApiException(this.message);

  @override
  String toString() => message;
}

/// Service layer responsible for ALL HTTP communication with the
/// JSONPlaceholder REST API (https://jsonplaceholder.typicode.com).
///
/// This is the only class in the app that knows about URLs, HTTP verbs,
/// status codes, or JSON encoding/decoding. Controllers and widgets never
/// call `http` directly -- they go through this service, which keeps API
/// concerns fully separated from UI and state-management code.
///
/// Endpoint reference (per the official guide,
/// https://jsonplaceholder.typicode.com/guide):
///   GET    /posts       -> list resources
///   POST   /posts       -> create a resource
///   PUT    /posts/:id   -> replace a resource
///   DELETE /posts/:id   -> delete a resource
class CourseApiService {
  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';
  static const String _endpoint = '/posts';
  static const Duration _timeout = Duration(seconds: 10);

  /// GET /posts?_limit=[limit] -- fetches the course list.
  Future<List<CourseModel>> fetchCourses({int limit = 10}) async {
    final uri = Uri.parse('$_baseUrl$_endpoint?_limit=$limit');

    late final http.Response response;
    try {
      response = await http.get(uri).timeout(_timeout);
    } catch (_) {
      throw CourseApiException(
        'Could not reach the server. Please check your internet connection.',
      );
    }

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => CourseModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw CourseApiException('Failed to load courses (${response.statusCode})');
  }

  /// POST /posts -- creates a new course.
  Future<CourseModel> createCourse(CourseModel course) async {
    final uri = Uri.parse('$_baseUrl$_endpoint');

    late final http.Response response;
    try {
      response = await http.post(
        uri,
        headers: const {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(course.toJson()),
      ).timeout(_timeout);
    } catch (_) {
      throw CourseApiException(
        'Could not reach the server. Please check your internet connection.',
      );
    }

    if (response.statusCode == 201) {
      return CourseModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw CourseApiException('Failed to create course (${response.statusCode})');
  }

  /// PUT /posts/:id -- replaces an existing course's details.
  Future<CourseModel> updateCourse(CourseModel course) async {
    final uri = Uri.parse('$_baseUrl$_endpoint/${course.id}');

    late final http.Response response;
    try {
      response = await http.put(
        uri,
        headers: const {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(course.toJson()),
      ).timeout(_timeout);
    } catch (_) {
      throw CourseApiException(
        'Could not reach the server. Please check your internet connection.',
      );
    }

    if (response.statusCode == 200) {
      return CourseModel.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw CourseApiException('Failed to update course (${response.statusCode})');
  }

  /// DELETE /posts/:id -- deletes a course.
  Future<void> deleteCourse(int id) async {
    final uri = Uri.parse('$_baseUrl$_endpoint/$id');

    late final http.Response response;
    try {
      response = await http.delete(uri).timeout(_timeout);
    } catch (_) {
      throw CourseApiException(
        'Could not reach the server. Please check your internet connection.',
      );
    }

    if (response.statusCode != 200) {
      throw CourseApiException('Failed to delete course (${response.statusCode})');
    }
  }
}
