import 'dart:async';

Future<void> settleWrite(
  Future<void> write, {
  Duration wait = const Duration(seconds: 6),
}) async {
  try {
    await write.timeout(wait);
  } on TimeoutException {
    // Allow the write to complete in the background without blocking the caller.
  }
}
