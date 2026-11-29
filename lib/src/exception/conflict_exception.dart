/// The server answered 409, e.g. a format that has not been converted yet, a task that
/// cannot be retried, an e-mail address already in use or the last administrator.
class ConflictException implements Exception {
  final String? message;

  ConflictException([this.message]);

  String errMsg() => message ?? 'the server responded with a 409';

  @override
  String toString() => 'ConflictException: ' + errMsg();
}
