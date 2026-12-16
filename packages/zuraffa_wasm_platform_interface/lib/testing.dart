/// Test doubles and the conformance check every `zuraffa_wasm` platform
/// implementation runs (zuraffa_codegen#751).
library;

import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';

import 'src/compiled_wasm_module.dart';
import 'src/wasm_platform.dart';
import 'src/wasm_value.dart';

/// A recording [ZuraffaWasmPlatform] for tests.
///
/// It keeps the token of the real contract (it extends the contract class),
/// records every invocation, and answers the canned results a suite sets.
class FakeZuraffaWasmPlatform extends ZuraffaWasmPlatform {
  /// The methods invoked so far, in order.
  final List<String> invocations = <String>[];

  /// Whether [isSupported] answers true.
  bool supported = true;

  /// The values [invoke] answers.
  List<WasmValue> values = const [WasmI32(0)];

  /// The failure [invoke] answers instead of [values], when set.
  AppFailure? failure;

  /// How many times [dispose] ran.
  int disposeCount = 0;

  @override
  Future<Result<bool, AppFailure>> isSupported(ZfaContext context) async {
    invocations.add('isSupported');
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(supported);
  }

  @override
  Future<Result<CompiledWasmModule, AppFailure>> compile({
    required String id,
    required Uint8List bytes,
    required ZfaContext context,
  }) async {
    invocations.add('compile:$id');
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return Ok(CompiledWasmModule(id: id, byteLength: bytes.lengthInBytes));
  }

  @override
  Future<Result<List<WasmValue>, AppFailure>> invoke({
    required String id,
    required String export,
    List<WasmValue> args = const [],
    required ZfaContext context,
  }) async {
    invocations.add('invoke:$id:$export');
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    final error = failure;
    if (error != null) return Err(error);
    return Ok(values);
  }

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    invocations.add('unload:$id');
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    return const Ok(null);
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}

/// Runs the platform conformance check against [platform]:
///
/// 1. it can be installed through the token-checked [ZuraffaWasmPlatform.instance]
///    slot, and a subclass can replace it;
/// 2. a cancelled context answers a typed [CancelledFailure], never a value;
/// 3. [ZuraffaWasmPlatform.dispose] is idempotent and does not throw.
Future<void> runZuraffaWasmPlatformConformance(
  ZuraffaWasmPlatform platform,
) async {
  final previous = ZuraffaWasmPlatform.instance;
  try {
    ZuraffaWasmPlatform.instance = platform;
    if (!identical(ZuraffaWasmPlatform.instance, platform)) {
      throw StateError('instance = platform did not install the platform');
    }

    final cancellation = CancellationToken()..cancel('conformance');
    final cancelled = ZfaContext.root(cancellation: cancellation);
    final result = await platform.invoke(
      id: 'conformance',
      export: 'conformance',
      context: cancelled,
    );
    if (result.isOk) {
      throw StateError('a cancelled context must answer a failure');
    }
    if (result.errorOrNull is! CancelledFailure) {
      throw StateError(
        'a cancelled context must answer a CancelledFailure, '
        'got ${result.errorOrNull}',
      );
    }

    await platform.dispose();
    await platform.dispose();
  } finally {
    ZuraffaWasmPlatform.instance = previous;
  }
}
