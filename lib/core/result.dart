/// Outcome of a business operation: success flag plus a user-facing message.
class Result {
  final bool ok;
  final String message;

  const Result.ok(this.message) : ok = true;
  const Result.fail(this.message) : ok = false;

  @override
  String toString() => '${ok ? 'OK' : 'FAIL'}: $message';
}
