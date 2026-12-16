import 'dart:async';

import 'package:zuraffa_core/zuraffa_core.dart';

/// The injected transport seam (moved from the adapters): the consuming
/// app (or native shell) supplies the actual channel call.
typedef ChannelInvoke = FutureOr<Object?> Function(
  String method,
  Map<String, Object?> args,
);

/// The adapter's taxonomy hook: map a native code to its typed failure, or
/// return null to fall through to the core default.
typedef PlatformErrorMapper = AppFailure? Function(String code, String message);

/// Internal race result: the context (cancel or deadline) won before the
/// transport answered. Carries the typed failure to return.
class _EnvelopeAbort implements Exception {
  const _EnvelopeAbort(this.failure);

  final AppFailure failure;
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

    // The effective budget is the tightest of the envelope timeout and the
    // context's deadline. The deadline is read off the context's clock; the
    // wait itself is a real timer.
    final now = context.clock.now;
    final deadline = context.deadline;
    var remaining = timeout;
    var deadlineBound = false;
    if (deadline != null) {
      final untilDeadline = deadline.difference(now);
      if (!(untilDeadline <= remaining)) {
        remaining = untilDeadline;
        deadlineBound = true;
      }
    }
    if (remaining <= Duration.zero) {
      return Err(_timeoutFailure(method, deadlineBound: deadlineBound));
    }

    // One abort signal, completed by whichever of the timer or the
    // cancellation token fires first. Cancellation is cooperative: the
    // token's `onCancel` future is the checkpoint, so a token cancelled
    // mid-flight wins the race instead of being noticed only before the call.
    final abortSignal = Completer<AppFailure>();
    final timer = Timer(remaining, () {
      if (!abortSignal.isCompleted) {
        abortSignal.complete(
          _timeoutFailure(method, deadlineBound: deadlineBound),
        );
      }
    });
    unawaited(
      context.cancellation.onCancel.then((_) {
        if (!abortSignal.isCompleted) {
          final reason = context.cancellation.reason;
          abortSignal.complete(
            AppFailure.cancelled(
              message: reason?.toString() ?? 'Operation cancelled',
            ),
          );
        }
      }),
    );

    Object? raw;
    try {
      raw = await Future.any<Object?>([
        Future.sync(() => invoke(method, args)),
        abortSignal.future.then<Object?>(
          (failure) => throw _EnvelopeAbort(failure),
        ),
      ]);
    } on _EnvelopeAbort catch (abort) {
      return Err(abort.failure);
    } catch (error) {
      if (error is AppFailure) return Err(error);
      return Err(
        _native('channel_error', 'The platform call "$method" failed: $error'),
      );
    } finally {
      timer.cancel();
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

  /// The typed timeout for [method], naming which bound elapsed so a caller
  /// can tell the envelope's window from the context's deadline.
  AppFailure _timeoutFailure(
    String method, {
    required bool deadlineBound,
  }) => AppFailure.timeout(
    message: deadlineBound
        ? 'The platform call "$method" was aborted: the context deadline elapsed.'
        : 'The platform call "$method" exceeded the timeout window.',
    code: 'timeout',
  );

  /// Evaluates the adapter's taxonomy hook, falling back to the core
  /// default for unmapped codes.
  AppFailure _native(String code, String message) =>
      mapNativeError?.call(code, message) ?? defaultWasmFailure(code, message);
}
