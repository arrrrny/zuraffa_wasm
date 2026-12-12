import 'package:zuraffa_core/zuraffa_core.dart';

/// The Android taxonomy: maps a native channel code to its typed
/// [AppFailure]. Unknown codes are preserved verbatim as
/// [AppFailure.unexpected] rather than dropped.
AppFailure mapAndroidWasmFailure(String code, String message) => switch (code) {
  'user_cancelled' => AppFailure.cancelled(message: message, code: code),
  'timeout' => AppFailure.timeout(message: message, code: code),
  'permission_denied' => AppFailure.policyDenied(message: message, code: code),
  'unauthenticated' => AppFailure.unauthenticated(message: message, code: code),
  'api_unavailable' ||
  'not_supported' => AppFailure.unexpected(message: message, code: code),
  _ => AppFailure.unexpected(message: message, code: code),
};
