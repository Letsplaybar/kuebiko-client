/// The login needs the second factor (#20): `required` (no code sent), `wrong` (a wrong or used code) or `locked`
/// (too many wrong codes, try again later).
class TwoFactorException implements Exception {
  const TwoFactorException(this.kind);

  final String kind;

  bool get required => kind == 'required';
  bool get wrong => kind == 'wrong';
  bool get locked => kind == 'locked';

  @override
  String toString() => 'TwoFactorException($kind)';
}
