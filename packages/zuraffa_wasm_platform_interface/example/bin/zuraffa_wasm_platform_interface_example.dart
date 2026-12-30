// Self-verifying offline example for zuraffa_wasm_platform_interface.
// Covers REQ-03..REQ-05 from ../../../EXAMPLE_PLAN.md.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

final class _AssertionFailure implements Exception {
  _AssertionFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

void _check(bool condition, String message) {
  if (!condition) {
    throw _AssertionFailure(message);
  }
}

void _pass(String reqId, String title) {
  stdout.writeln('[PASS] $reqId: $title');
}

// Minimal valid WebAssembly module exporting `add(i32, i32) -> i32`.
Uint8List _minimalAddWasmModule() {
  return Uint8List.fromList([
    // magic + version
    0x00, 0x61, 0x73, 0x6D, 0x01, 0x00, 0x00, 0x00,
    // Type section (id=1): 1 func type (i32, i32) -> (i32)
    0x01, 0x07, 0x01, 0x60, 0x02, 0x7F, 0x7F, 0x01, 0x7F,
    // Function section (id=3): 1 func with type index 0
    0x03, 0x02, 0x01, 0x00,
    // Export section (id=7): export "add" -> func 0
    0x07, 0x07, 0x01, 0x03, 0x61, 0x64, 0x64, 0x00, 0x00,
    // Code section (id=10): 1 body: 0 locals, local.get 0, local.get 1, i32.add, end
    0x0A, 0x09, 0x01, 0x07, 0x00, 0x20, 0x00, 0x20, 0x01, 0x6A, 0x0B,
  ]);
}

Future<void> _runReq03() async {
  // All WasmKind variants referenced.
  _check(
    WasmKind.values.toSet().containsAll(const {
      WasmKind.i32,
      WasmKind.i64,
      WasmKind.f32,
      WasmKind.f64,
    }),
    'WasmKind missing variant',
  );

  final i32 = const WasmI32(42);
  final i64 = WasmI64(BigInt.parse('9007199254740993'));
  const f32 = WasmF32(1.5);
  const f64 = WasmF64(3.14159);

  // Exhaustive WasmValue switch + encode/decode round-trips.
  for (final val in <WasmValue>[i32, i64, f32, f64]) {
    final encoded = val.encode();
    final decoded = WasmValue.decode(encoded);
    final ok = switch (val) {
      WasmI32(:final value) => decoded is WasmI32 && decoded.value == value,
      WasmI64(:final value) => decoded is WasmI64 && decoded.value == value,
      // Documented contract: WasmValue.decode maps raw Dart doubles to WasmF64.
      WasmF32(:final value) => decoded is WasmF64 && decoded.value == value,
      WasmF64(:final value) => decoded is WasmF64 && decoded.value == value,
    };
    _check(ok, 'WasmValue round-trip failed for $val -> $decoded');
  }

  // Edge float values.
  _check(
    (WasmValue.decode(double.nan) as WasmF64).value.isNaN,
    'NaN decode failed',
  );
  _check(
    (WasmValue.decode(double.infinity) as WasmF64).value.isInfinite,
    'Infinity decode failed',
  );

  // decodeWasmValues valid + malformed payload handling.
  final decodedOk = decodeWasmValues(
    const Ok<Map<String, Object?>?, AppFailure>({
      'values': [7, '1234567890123456789', 2.5],
    }),
  );
  _check(
    decodedOk.isOk && decodedOk.valueOrNull!.length == 3,
    'decodeWasmValues valid payload failed',
  );
  final decodedMissing = decodeWasmValues(
    const Ok<Map<String, Object?>?, AppFailure>({}),
  );
  _check(decodedMissing.isErr, 'decodeWasmValues should reject missing list');
  final decodedBad = decodeWasmValues(
    const Ok<Map<String, Object?>?, AppFailure>({
      'values': ['not-a-bigint'],
    }),
  );
  _check(decodedBad.isErr, 'decodeWasmValues should reject invalid i64 string');

  // CompiledWasmModule, WasmExecutionRequest, WasmEngine, exceptions, unload helper.
  final wasmBytes = _minimalAddWasmModule();
  const compiled = CompiledWasmModule(id: 'mod-1', byteLength: 41);
  _check(
    compiled.id == 'mod-1' && compiled.byteLength == 41,
    'CompiledWasmModule mismatch',
  );
  final req = WasmExecutionRequest(
    moduleBytes: wasmBytes,
    export: 'add',
    args: const [WasmI32(10), WasmI32(32)],
  );
  _check(
    req.export == 'add' && req.args.length == 2,
    'WasmExecutionRequest mismatch',
  );

  final engine = WasmEngine(wasmBytes, instructionBudget: 10000);
  _check(engine.exports.contains('add'), 'WasmEngine missing add export');
  final sum = engine.invoke('add', const [WasmI32(19), WasmI32(23)]);
  _check(
    sum.length == 1 &&
        sum.single is WasmI32 &&
        (sum.single as WasmI32).value == 42,
    'WasmEngine.invoke(add) returned unexpected result: $sum',
  );

  const engineEx = WasmEngineException('trap', 'division by zero');
  const wasmEx = WasmException('malformed', 'bad bytes', recoverable: false);
  _check(
    engineEx.toString().contains('trap') &&
        wasmEx.toString().contains('malformed') &&
        !wasmEx.recoverable,
    'Exception toString mismatch',
  );

  final unloadOk = unloadWasmModule(
    const Ok<Map<String, Object?>?, AppFailure>({}),
  );
  _check(unloadOk.isOk, 'unloadWasmModule ok failed');

  _pass('REQ-03', 'Value Types, Engine, Exceptions & Helpers');
}

Future<void> _runReq04() async {
  // Default error mapper preserves unknown codes verbatim.
  final mappedUnknown = defaultWasmFailure('vendor_xyz', 'custom detail');
  _check(
    mappedUnknown is UnexpectedFailure && mappedUnknown.code == 'vendor_xyz',
    'defaultWasmFailure lost unknown code: $mappedUnknown',
  );
  _check(
    defaultWasmFailure('timeout', 'late') is TimeoutFailure,
    'defaultWasmFailure timeout mismatch',
  );
  _check(
    defaultWasmFailure('permission_denied', 'no') is PolicyDeniedFailure,
    'defaultWasmFailure permission_denied mismatch',
  );

  Future<Object?> fakeInvokeImpl(
    String method,
    Map<String, Object?> args,
  ) async {
    if (method == 'slow') {
      await Future<void>.delayed(const Duration(seconds: 5));
      return const {'ok': true};
    }
    if (method == 'err') {
      return const {
        'error': {'code': 'custom_code', 'message': 'native boom'},
      };
    }
    return const {'ok': true};
  }

  AppFailure? customMapperImpl(String code, String message) =>
      code == 'custom_code'
      ? AppFailure.policyDenied(message: message, code: code)
      : null;
  final ChannelInvoke fakeInvoke = fakeInvokeImpl;
  final PlatformErrorMapper customMapper = customMapperImpl;

  final envelope = PlatformWasmEnvelope(
    invoke: fakeInvoke,
    mapNativeError: customMapper,
    timeout: const Duration(milliseconds: 80),
  );
  final ctx = ZfaContext.root();
  _check((await envelope.call('ok', const {}, ctx)).isOk, 'envelope ok failed');
  final errRes = await envelope.call('err', const {}, ctx);
  _check(errRes.isErr, 'envelope err should return Err');

  // Pre-cancelled context short-circuits immediately.
  final preToken = CancellationToken()..cancel('already stopped');
  final preRes = await envelope.call(
    'ok',
    const {},
    ZfaContext.root(cancellation: preToken),
  );
  _check(preRes.isErr, 'envelope pre-cancelled failed');

  // Mid-flight cancel wins race before slow transport responds.
  final midToken = CancellationToken();
  final timer = Timer(
    const Duration(milliseconds: 20),
    () => midToken.cancel('mid-flight'),
  );
  final midRes = await envelope.call(
    'slow',
    const {},
    ZfaContext.root(cancellation: midToken),
  );
  timer.cancel();
  _check(midRes.isErr, 'envelope mid-flight cancel failed');

  // IsolateComputePool + WasmIsolateRuntime + IsolateWasmPlatform.
  const pool = IsolateComputePool(timeout: Duration(seconds: 5));
  const runtime = WasmIsolateRuntime(computePool: pool);
  final WasmPort platform = IsolateWasmPlatform(runtime: runtime);
  final wasmBytes = _minimalAddWasmModule();
  final sup = await platform.isSupported(ctx);
  _check(
    sup.isOk && sup.valueOrNull == true,
    'IsolateWasmPlatform not supported',
  );
  final comp = await platform.compile(id: 'm1', bytes: wasmBytes, context: ctx);
  _check(comp.isOk, 'IsolateWasmPlatform compile failed');
  final inv = await platform.invoke(
    id: 'm1',
    export: 'add',
    args: const [WasmI32(20), WasmI32(22)],
    context: ctx,
  );
  _check(
    inv.isOk &&
        inv.valueOrNull!.length == 1 &&
        (inv.valueOrNull!.single as WasmI32).value == 42,
    'IsolateWasmPlatform invoke returned unexpected: $inv',
  );
  _check(
    (await platform.unload(id: 'm1', context: ctx)).isOk,
    'IsolateWasmPlatform unload failed',
  );
  await (platform as ZuraffaWasmPlatform).dispose();
  await ZuraffaWasmPlatform.resetForTesting();

  _pass(
    'REQ-04',
    'Channel Envelope, Error Mapper, Isolate Pool & Default Platform',
  );
}

Future<void> _runReq05() async {
  final fake = FakeZuraffaWasmPlatform();
  await runZuraffaWasmPlatformConformance(fake);
  await fake.dispose();
  _check(
    fake.disposeCount >= 1,
    'FakeZuraffaWasmPlatform.disposeCount did not increment',
  );
  await runZuraffaWasmPlatformConformance(FakeZuraffaWasmPlatform());

  _pass('REQ-05', 'Platform Conformance Suite');
}

Future<void> main() async {
  await _runReq03();
  await _runReq04();
  await _runReq05();
  stdout.writeln('ALL CHECKS PASSED');
}
