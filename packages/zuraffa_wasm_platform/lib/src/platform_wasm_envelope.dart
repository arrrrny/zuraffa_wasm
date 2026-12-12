import 'dart:async';

import 'package:zuraffa_core/zuraffa_core.dart';

/// The injected transport seam (moved from the adapters): the consuming
/// app (or native shell) supplies the actual channel call.
typedef ChannelInvoke =
    FutureOr<Object?> Function(String method, Map<String, Object?> args);

/// The adapter's taxonomy hook: map a native code to its typed failure, or
/// return null to fall through to the core default.
typedef PlatformErrorMapper = AppFailure? Function(String code, String message);

/// Sentinel for the envelope's own timeout: thrown by the `onTimeout`
/// callback and converted to a typed `timeout` failure — never observable
/// outside [call].
class _EnvelopeTimeout implements Exception {
  const _EnvelopeTimeout();
}

/// The core default taxonomy for a native platform code: every transport or
/// platform error is mapped into a typed [AppFailure], never a raw exception.
AppFailure defaultWasmFailure(String code, String message) => switch (code) {
  'timeout' => AppFailure.timeout(message: message, code: code),
  'cancelled' ||
  'user_cancelled' => AppFailure.cancelled(message: message, code: code),
  'permission_denied' => AppFailure.policyDenied(message: message, code: code),
  'unauthenticated' => AppFailure.unauthenticated(message: message, code: code),
  // The native codes carry no dns/tls/connect/protocol/timeout detail, so
  // the reason is genuinely unknown here rather than mis-mapped.
  'network' || 'network_error' => AppFailure.network(
    message: message,
    code: code,
    reason: NetworkFailureReason.unknown,
  ),
  _ => AppFailure.unexpected(message: message, code: code),
};

/// The shared channel envelope: every adapter platform call goes through
/// [call] — success payloads decode to the returned map, native error
/// payloads and thrown transport failures surface as typed [AppFailure]s
/// (built by the calling adapter's taxonomy or the core default), and a call
/// past [timeout] surfaces as a typed `timeout`. A cancelled or expired
/// [ZfaContext] short-circuits the call with its own typed failure.
class PlatformWasmEnvelope {
  final ChannelInvoke invoke;
  final Duration timeout;
  final PlatformErrorMapper? mapNativeError;

  const PlatformWasmEnvelope({
    required this.invoke,
    this.mapNativeError,
    this.timeout = const Duration(seconds: 30),
  });

  Future<Result<Map<String, Object?>?, AppFailure>> call(
    String method,
    Map<String, Object?> args,
    ZfaContext context,
  ) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);

    Object? raw;
    try {
      raw = await Future.sync(
        () => invoke(method, args),
      ).timeout(timeout, onTimeout: () => throw const _EnvelopeTimeout());
    } on _EnvelopeTimeout {
      return Err(
        _native(
          'timeout',
          'The platform call "$method" exceeded the timeout window.',
        ),
      );
    } catch (error) {
      if (error is AppFailure) return Err(error);
      return Err(
        _native('channel_error', 'The platform call "$method" failed: $error'),
      );
    }

    if (raw == null) return const Ok(null);
    if (raw is! Map) {
      return Err(
        _native(
          'malformed_response',
          'The platform call "$method" returned a non-map payload: $raw',
        ),
      );
    }

    final result = Map<String, Object?>.from(raw);
    final error = result['error'];
    if (error is Map) {
      final payload = Map<String, Object?>.from(error);
      return Err(
        _native(
          (payload['code'] as String?) ?? 'unknown',
          (payload['message'] as String?) ?? '',
        ),
      );
    }
    return Ok(result);
  }

  /// Evaluates the adapter's taxonomy hook, falling back to the core
  /// default for unmapped codes.
  AppFailure _native(String code, String message) =>
      mapNativeError?.call(code, message) ?? defaultWasmFailure(code, message);
}
