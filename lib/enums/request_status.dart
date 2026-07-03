/// Generic states for any asynchronous request (e.g. an API call).
/// Used by [CourseController] to drive loading/success/error UI states.
enum RequestStatus { idle, loading, success, error }
