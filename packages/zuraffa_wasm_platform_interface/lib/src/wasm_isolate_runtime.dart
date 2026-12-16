/// Real isolate-isolated WebAssembly execution over the [ZfaComputePool] seam
/// (zuraffa_core#349) with cooperative, deadline and timeout cancellation
/// (zuraffa_core#362).
///
/// [WasmIsolateRuntime] hands the pure-Dart [WasmEngine] invocation to an
/// [IsolateComputePool]: the work runs on a spawned isolate, and the isolate is
/// killed the moment the ambient [ZfaContext] is cancelled or its deadline
/// elapses. Killing is what makes cancellation real mid-flight: the
/// interpreter may be inside an unbounded WASM loop, and no cooperative
/// checkpoint inside foreign WASM code could ever run.
library;

import 'package:zuraffa_core/zuraffa_core.dart';

import 'isolate_compute_pool.dart';
import 'wasm_engine.dart';
import 'wasm_value.dart';

/// One execution request: a WASM module, the export to run, and its args.
///
/// Every field is isolate-sendable (bytes, a string and plain value objects),
/// which is what lets the request cross the spawn boundary unchanged.
class WasmExecutionRequest {
  const WasmExecutionRequest({
    required this.moduleBytes,
    required this.export,
    this.args = const [],
  });

  /// The WASM binary to execute.
  final List<int> moduleBytes;

  /// The name of the exported function to invoke.
  final String export;

  /// The typed arguments, matching the export's parameter types.
  final List<WasmValue> args;
}

/// The isolate-side answer: results, or the typed engine failure.
class _WasmOutcome {
  const _WasmOutcome.success(List<WasmValue> this.values)
    : code = null,
      message = null;

  const _WasmOutcome.failure(String this.code, String this.message)
    : values = null;

  final List<WasmValue>? values;
  final String? code;
  final String? message;
}

/// The work the pool isolate runs: decode, execute, answer. A top-level
/// function so it is sendable, and it never throws across the isolate
/// boundary.
_WasmOutcome _executeWasm(WasmExecutionRequest request) {
  try {
    final engine = WasmEngine(request.moduleBytes);
    return _WasmOutcome.success(engine.invoke(request.export, request.args));
  } on WasmEngineException catch (error) {
    return _WasmOutcome.failure(error.code, error.message);
  } on Object catch (error) {
    return _WasmOutcome.failure('wasm_trap', '$error');
  }
}

/// Runs WASM on a spawned isolate and honours the ambient [ZfaContext].
///
/// The runtime owns no isolate itself: [computePool] is the execution seam
/// (an [IsolateComputePool] by default, and any [ZfaComputePool] in a test),
/// which keeps this class a pure adapter from the wasm domain to the kernel.
class WasmIsolateRuntime {
  const WasmIsolateRuntime({this.computePool = const IsolateComputePool()});

  /// The off-main-isolate execution seam every call runs through.
  final ZfaComputePool computePool;

  /// Executes [request] on the configured compute pool.
  Future<Result<List<WasmValue>, AppFailure>> execute(
    WasmExecutionRequest request,
    ZfaContext context,
  ) async {
    final result = await computePool.run<WasmExecutionRequest, _WasmOutcome>(
      request,
      _executeWasm,
      context: context,
    );
    return result.flatMap((outcome) {
      final values = outcome.values;
      if (values != null) return Ok<List<WasmValue>, AppFailure>(values);
      return Err<List<WasmValue>, AppFailure>(
        _failure(outcome.code!, outcome.message!),
      );
    });
  }

  static AppFailure _failure(String code, String message) => switch (code) {
    'wasm_export_not_found' => AppFailure.notFound(
      message: message,
      code: code,
    ),
    _ => AppFailure.unexpected(message: message, code: code),
  };
}
