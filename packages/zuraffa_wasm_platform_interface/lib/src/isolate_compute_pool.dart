/// A real, isolate-backed [ZfaComputePool] (zuraffa_core#349).
///
/// The kernel owns the contract; this is the Layer 3 provider the wasm plugin
/// runs its engine through: every [run] spawns one isolate, executes the work
/// there, and kills that isolate when the ambient [ZfaContext] is cancelled or
/// its deadline elapses. Killing is the only cancellation that reaches foreign
/// code (WASM loops cannot observe a Dart checkpoint), so it is the baseline
/// behavior rather than an option.
library;

import 'dart:async';
import 'dart:isolate';

import 'package:zuraffa_core/zuraffa_core.dart';

/// The message that hands the pool isolate its work and reply port.
class _PoolRequest {
  const _PoolRequest(this.reply, this.input, this.work);

  final SendPort reply;
  final Object? input;
  final Object? Function(Object?) work;
}

/// A successful work result, sent back from the isolate.
class _PoolSuccess {
  const _PoolSuccess(this.value);

  final Object? value;
}

/// A work error, sent back from the isolate.
class _PoolFailure {
  const _PoolFailure(this.message);

  final String message;
}

/// The pool isolate entry: run the work, answer, never let an error escape as
/// an uncaught isolate error.
void _poolEntry(_PoolRequest request) {
  try {
    request.reply.send(_PoolSuccess(request.work(request.input)));
  } on Object catch (error) {
    request.reply.send(_PoolFailure('$error'));
  }
}

/// Runs pure functions on a spawned isolate (zuraffa_core#349).
///
/// [work] crosses the isolate boundary, so it must be sendable: a top-level
/// or static function, or a closure capturing only sendable values. The same
/// holds for [input] and the returned value.
///
/// Cancellation is real mid-flight: the running isolate is killed, not merely
/// abandoned, so unbounded work stops with the typed failure.
class IsolateComputePool implements ZfaComputePool {
  const IsolateComputePool({this.timeout = const Duration(seconds: 30)});

  /// The wall-clock cap on one run, tightened by the context deadline.
  final Duration timeout;

  @override
  Future<Result<O, AppFailure>> run<I, O>(
    I input,
    O Function(I) work, {
    ZfaContext? context,
  }) async {
    final abort = context?.abortFailure;
    if (abort != null) return Err(abort);

    final reply = ReceivePort();
    final exit = ReceivePort();
    final errors = ReceivePort();
    final Isolate isolate;
    try {
      isolate = await Isolate.spawn(
        _poolEntry,
        _PoolRequest(reply.sendPort, input, (value) => work(value as I)),
        debugName: 'zfa_compute_pool',
        onExit: exit.sendPort,
        onError: errors.sendPort,
        errorsAreFatal: true,
      );
    } on Object catch (error, stackTrace) {
      reply.close();
      exit.close();
      errors.close();
      return Err(AppFailure.from(error, stackTrace));
    }

    final outcome = Completer<Result<O, AppFailure>>();
    void settle(Result<O, AppFailure> result) {
      if (!outcome.isCompleted) outcome.complete(result);
    }

    final replySub = reply.listen((message) {
      switch (message) {
        case _PoolSuccess(:final value):
          settle(Ok(value as O));
        case _PoolFailure(:final message):
          settle(
            Err(
              AppFailure.unexpected(
                message: 'Isolate work failed: $message',
                code: 'isolate_work_error',
              ),
            ),
          );
        default:
          settle(
            Err(
              AppFailure.unexpected(
                message: 'Unexpected compute-pool message: $message',
                code: 'isolate_protocol',
              ),
            ),
          );
      }
    });
    final exitSub = exit.listen((_) {
      settle(
        Err(
          AppFailure.unexpected(
            message: 'The compute isolate exited before answering.',
            code: 'isolate_exit',
          ),
        ),
      );
    });
    final errorSub = errors.listen((message) {
      settle(
        Err(
          AppFailure.unexpected(
            message: 'The compute isolate crashed: $message',
            code: 'isolate_error',
          ),
        ),
      );
    });

    void kill() => isolate.kill(priority: Isolate.immediate);

    Timer? timer;
    final clock = context?.clock ?? const ZfaSystemClock();
    final deadline = context?.deadline;
    var wait = timeout;
    var deadlineBound = false;
    if (deadline != null) {
      final untilDeadline = deadline.difference(clock.now);
      if (untilDeadline <= wait) {
        wait = untilDeadline;
        deadlineBound = true;
      }
    }
    if (wait <= Duration.zero) {
      kill();
      settle(Err(_timeoutFailure(deadlineBound)));
    } else {
      timer = Timer(wait, () {
        kill();
        settle(Err(_timeoutFailure(deadlineBound)));
      });
      final cancellation = context?.cancellation;
      if (cancellation != null) {
        unawaited(
          cancellation.onCancel.then((_) {
            kill();
            final reason = cancellation.reason;
            settle(
              Err(
                AppFailure.cancelled(
                  message: reason?.toString() ?? 'Operation cancelled',
                ),
              ),
            );
          }),
        );
      }
    }

    try {
      return await outcome.future;
    } finally {
      timer?.cancel();
      await replySub.cancel();
      await exitSub.cancel();
      await errorSub.cancel();
      reply.close();
      exit.close();
      errors.close();
    }
  }

  static AppFailure _timeoutFailure(bool deadlineBound) => AppFailure.timeout(
    message: deadlineBound
        ? 'The compute work was aborted: the context deadline elapsed.'
        : 'The compute work exceeded the timeout window.',
    code: 'timeout',
  );
}
