/// Data model representing a Course.
///
/// JSONPlaceholder has no dedicated "courses" resource, so per the
/// assignment we use its `/posts` endpoint as the backing resource and
/// map fields onto course concepts:
///   - `title` -> course title
///   - `body`  -> course description
///   - `userId` -> kept to satisfy the API's expected payload shape
///
/// See: https://jsonplaceholder.typicode.com/guide
class CourseModel {
  final int? id;
  final int userId;
  final String title;
  final String description;

  CourseModel({
    this.id,
    this.userId = 1,
    required this.title,
    required this.description,
  });

  factory CourseModel.fromJson(Map<String, dynamic> json) => CourseModel(
        id: json['id'] as int?,
        userId: (json['userId'] as int?) ?? 1,
        title: (json['title'] as String?) ?? '',
        description: (json['body'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'userId': userId,
        'title': title,
        'body': description,
      };

  CourseModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? description,
  }) {
    return CourseModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
    );
  }
}
