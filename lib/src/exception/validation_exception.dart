/// The server rejected the request parameters (422).
class ValidationException implements Exception {
  final String? message;

  ValidationException([this.message]);

  String errMsg() => message ?? 'the server responded with a 422';

  @override
  String toString() => 'ValidationException: ' + errMsg();
}
